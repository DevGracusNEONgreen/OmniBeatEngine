package backend.ai;

import haxe.Json;

typedef JsonCheck = {
	var ok:Bool;
	var kind:String;
	var error:String;
}

/**
 * Checks the JSON shape Character.loadCharacterFile and Song.parseJSON expect.
 * It does not load textures. The game also runs Song.parseJSON before a chart is saved.
 */
class JsonShape
{
	public static function check(raw:String):JsonCheck
	{
		if (raw == null || StringTools.trim(raw).length == 0)
			return {ok: false, kind: '', error: 'Empty JSON.'};
		var data:Dynamic = null;
		try
		{
			data = Json.parse(raw);
		}
		catch (e:Dynamic)
		{
			return {ok: false, kind: '', error: 'JSON did not parse.'};
		}
		if (data == null)
			return {ok: false, kind: '', error: 'JSON was empty.'};

		var chart:Dynamic = data;
		if (Reflect.hasField(data, 'song') && Type.typeof(Reflect.field(data, 'song')) == TObject)
			chart = Reflect.field(data, 'song');

		if (looksLikeChart(chart))
			return checkChart(chart);
		if (looksLikeCharacter(data))
			return checkCharacter(data);
		return {ok: false, kind: '', error: 'JSON is neither a psych_v1 chart nor a character file.'};
	}

	static function looksLikeChart(data:Dynamic):Bool
	{
		return data != null && (Reflect.hasField(data, 'notes') || Reflect.hasField(data, 'bpm') && Reflect.hasField(data, 'speed'));
	}

	static function looksLikeCharacter(data:Dynamic):Bool
	{
		return data != null && Reflect.hasField(data, 'image') && Reflect.hasField(data, 'animations');
	}

	static function checkChart(data:Dynamic):JsonCheck
	{
		if (data.notes == null || !Std.isOfType(data.notes, Array))
			return {ok: false, kind: 'chart', error: 'Chart is missing a notes array.'};
		if (data.bpm == null || Math.isNaN(Std.parseFloat(Std.string(data.bpm))))
			return {ok: false, kind: 'chart', error: 'Chart bpm must be a number.'};
		var sections:Array<Dynamic> = cast data.notes;
		for (i in 0...sections.length)
		{
			var section:Dynamic = sections[i];
			if (section == null || section.sectionNotes == null || !Std.isOfType(section.sectionNotes, Array))
				return {ok: false, kind: 'chart', error: 'Section $i is missing sectionNotes.'};
			var notes:Array<Dynamic> = cast section.sectionNotes;
			for (n in 0...notes.length)
			{
				var note:Dynamic = notes[n];
				if (note == null || !Std.isOfType(note, Array))
					return {ok: false, kind: 'chart', error: 'Note $n in section $i must be an array.'};
				var row:Array<Dynamic> = cast note;
				if (row.length < 3)
					return {ok: false, kind: 'chart', error: 'Note $n in section $i needs time, column, and sustain.'};
			}
		}
		return {ok: true, kind: 'chart', error: ''};
	}

	static function checkCharacter(data:Dynamic):JsonCheck
	{
		if (data.image == null || Std.string(data.image).length == 0)
			return {ok: false, kind: 'character', error: 'Character image path is empty.'};
		if (data.animations == null || !Std.isOfType(data.animations, Array))
			return {ok: false, kind: 'character', error: 'Character animations must be an array.'};
		var anims:Array<Dynamic> = cast data.animations;
		for (i in 0...anims.length)
		{
			var anim:Dynamic = anims[i];
			if (anim == null || anim.anim == null || anim.name == null)
				return {ok: false, kind: 'character', error: 'Animation $i needs anim and name. The loader reads both.'};
		}
		return {ok: true, kind: 'character', error: ''};
	}

	public static function fenced(text:String):Array<String>
	{
		var out:Array<String> = [];
		if (text == null)
			return out;
		var parts:Array<String> = text.split('```');
		var i:Int = 1;
		while (i < parts.length)
		{
			var block:String = parts[i];
			if (StringTools.startsWith(block, 'json'))
				block = block.substr(4);
			else if (StringTools.startsWith(block, 'JSON'))
				block = block.substr(4);
			else
			{
				i += 2;
				continue;
			}
			block = StringTools.trim(block);
			if (block.length > 0)
				out.push(block);
			i += 2;
		}
		return out;
	}
}
