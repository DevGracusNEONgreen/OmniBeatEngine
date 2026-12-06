package backend.ai;

import backend.Song;
import backend.ai.ToolIndex.ToolDef;
import backend.ai.MidiWriter.MidiNote;
import haxe.Json;
import haxe.io.Bytes;
import openfl.utils.Assets;

typedef AiContext = {
	var song:String;
	var songName:String;
	var character:String;
	var stage:String;
}

typedef AiLaunch = {
	var tool:ToolDef;
	var exe:String;
	var args:Array<String>;
	var summary:String;
}

class AiActions
{
	public static function contextFromPlay():AiContext
	{
		var song:String = Song.loadedChartSong != null ? Song.loadedChartSong : '';
		var songName:String = PlayState.SONG != null && PlayState.SONG.song != null ? PlayState.SONG.song : song;
		var stage:String = PlayState.SONG != null && PlayState.SONG.stage != null ? PlayState.SONG.stage : '';
		return {song: song, songName: songName, character: '', stage: stage};
	}

	public static function systemPrompt(context:AiContext, persona:String):String
	{
		var where:String = 'No chart is open.';
		if (context != null && context.song != null && context.song.length > 0)
			where = 'Current song id: ${context.song}. Display name: ${context.songName}. Stage: ${context.stage}.';
		if (context != null && context.character != null && context.character.length > 0)
			where += ' Current character: ${context.character}.';
		var who:String = persona == null || persona.length == 0 ? 'You are Grok Bot, the helper inside OmniBeat Engine.' : persona;
		return who + ' ' + where
			+ ' You can search a local registry of graphics and audio programs and ask to open files in them. '
			+ 'The player must confirm every launch. Never invent an executable path; use tool ids from search_tools. '
			+ 'FL Studio can only open a file or a MIDI export. It has no general remote-control API. '
			+ 'Request one action at a time.';
	}

	public static function needsConfirm(name:String):Bool
	{
		return name == 'open_program' || name == 'open_character_sprite' || name == 'open_stage_sprite' || name == 'open_song_audio'
			|| (name == 'export_chart_midi');
	}

	public static function runReadOnly(name:String, argsJson:String):String
	{
		var args:Dynamic = parseArgs(argsJson);
		if (name == 'search_tools')
		{
			var hits:Array<ToolDef> = ToolRegistry.search(str(args, 'query'), str(args, 'category'), 30);
			if (hits.length == 0)
				return 'No matching programs. Add some in tools.json next to the game.';
			var lines:Array<String> = [];
			for (tool in hits)
			{
				#if sys
				var exe:String = ToolRegistry.resolve(tool);
				var where:String = exe == null ? 'not installed' : exe;
				#else
				var where:String = 'desktop build required to launch';
				#end
				lines.push(tool.id + ' | ' + tool.name + ' | ' + tool.category + ' | ' + where);
			}
			return lines.join('\n');
		}
		return 'Unknown read-only tool.';
	}

	public static function prepare(name:String, argsJson:String, context:AiContext):{launch:AiLaunch, result:String, error:String}
	{
		var args:Dynamic = parseArgs(argsJson);
		if (name == 'export_chart_midi' && (str(args, 'openIn') == null || str(args, 'openIn').length == 0))
		{
			var written:String = writeMidi(songId(args, context));
			if (written == null)
				return {launch: null, result: null, error: #if sys 'Could not write a MIDI file for that chart.' #else 'MIDI export needs the desktop build.' #end};
			return {launch: null, result: 'Wrote ' + written, error: null};
		}
		#if !desktop
		return {launch: null, result: null, error: 'External programs can only be launched from the desktop build. The chat still works here.'};
		#else
		var prepared:AiLaunch = switch (name)
		{
			case 'open_program':
				launchFor(str(args, 'tool'), str(args, 'file'), true);
			case 'open_character_sprite':
				launchFor(str(args, 'tool'), characterImage(str(args, 'character') != null && str(args, 'character').length > 0 ? str(args, 'character') : (context == null ? '' : context.character)), false);
			case 'open_stage_sprite':
				launchFor(str(args, 'tool'), stageImage(str(args, 'stage') != null && str(args, 'stage').length > 0 ? str(args, 'stage') : (context == null ? '' : context.stage), str(args, 'image')), false);
			case 'open_song_audio':
				launchFor(str(args, 'tool'), songAudio(songId(args, context)), false);
			case 'export_chart_midi':
				var midi:String = writeMidi(songId(args, context));
				if (midi == null)
					null;
				else
					launchFor(str(args, 'openIn'), midi, false);
			default:
				null;
		}
		if (prepared == null)
			return {launch: null, result: null, error: 'Could not prepare that action. Check the tool id and that the file exists inside the game folder.'};
		return {launch: prepared, result: null, error: null};
		#end
	}

	public static function launch(request:AiLaunch):String
	{
		#if !desktop
		return 'External programs can only be launched from the desktop build.';
		#else
		if (request == null || request.exe == null)
			return 'Nothing to launch.';
		try
		{
			var process = new sys.io.Process(request.exe, request.args, true);
			process.close();
			return 'Launched ' + request.tool.name + '.';
		}
		catch (e:Dynamic)
		{
			return 'Could not launch ' + request.tool.name + '.';
		}
		#end
	}

	static function launchFor(toolId:String, file:String, fileOptional:Bool):AiLaunch
	{
		var tool:ToolDef = ToolRegistry.find(toolId);
		if (tool == null)
			return null;
		var exe:String = ToolRegistry.resolve(tool);
		if (exe == null)
			return null;
		if (!fileOptional && (file == null || file.length == 0))
			return null;
		if (file != null && file.length > 0 && !fileAllowed(file))
			return null;
		var args:Array<String> = ToolIndex.substitute(tool.args, file);
		return {
			tool: tool,
			exe: exe,
			args: args,
			summary: tool.name + '\n' + exe + (args.length > 0 ? '\n' + args.join(' ') : '')
		};
	}

	static function fileAllowed(path:String):Bool
	{
		#if !desktop
		return false;
		#else
		if (path.indexOf('\n') >= 0 || path.indexOf('\r') >= 0)
			return false;
		if (!FileSystem.exists(path))
			return false;
		var root:String = FileSystem.absolutePath(Sys.getCwd());
		var file:String = FileSystem.absolutePath(path);
		#if windows
		root = root.toLowerCase();
		file = file.toLowerCase();
		#end
		return ToolIndex.isInside(root, file);
		#end
	}

	public static function writeMidi(song:String):String
	{
		var chart:SwagSong = loadChart(song);
		if (chart == null || chart.notes == null)
			return null;
		var notes:Array<MidiNote> = [];
		for (section in chart.notes)
		{
			if (section == null || section.sectionNotes == null)
				continue;
			for (note in section.sectionNotes)
			{
				if (note == null || note.length < 2)
					continue;
				var column:Int = Std.int(note[1]);
				if (column < 0)
					continue;
				notes.push({
					timeMs: note[0],
					lengthMs: note.length > 2 ? note[2] : 0,
					lane: column % 4,
					player: column < 4
				});
			}
		}
		var bytes:Bytes = MidiWriter.build(notes, chart.bpm);
		#if !sys
		return null;
		#else
		try
		{
			if (!FileSystem.exists('exports'))
				FileSystem.createDirectory('exports');
			if (!FileSystem.exists('exports/midi'))
				FileSystem.createDirectory('exports/midi');
			var name:String = Paths.formatToSongPath(chart.song != null ? chart.song : song);
			if (name.length == 0)
				name = 'chart';
			var path:String = 'exports/midi/$name.mid';
			File.saveBytes(path, bytes);
			return path;
		}
		catch (e:Dynamic)
		{
			trace('MIDI export failed: $e');
			return null;
		}
		#end
	}

	static function loadChart(song:String):SwagSong
	{
		if ((song == null || song.length == 0) && PlayState.SONG != null)
			return PlayState.SONG;
		if (song == null || song.length == 0)
			return null;
		var id:String = Paths.formatToSongPath(song);
		try
		{
			return Song.getChart(id, id);
		}
		catch (e:Dynamic)
		{
			return null;
		}
	}

	public static function characterImage(id:String):String
	{
		if (id == null || id.length == 0)
			return null;
		var raw:String = readText(Paths.json('characters/' + Paths.formatToSongPath(id)));
		if (raw == null)
			return null;
		var image:String = null;
		try
		{
			image = Json.parse(raw).image;
		}
		catch (e:Dynamic)
		{
			return null;
		}
		if (image == null)
			return null;
		return existingPath(Paths.getPath('images/$image.png', IMAGE));
	}

	public static function stageImage(stage:String, image:String):String
	{
		if (image != null && image.length > 0)
			return existingPath(Paths.getPath(image, IMAGE));
		if (stage == null || stage.length == 0)
			return null;
		var raw:String = readText(stageJson(stage));
		if (raw == null)
			return null;
		try
		{
			var preload:Dynamic = Json.parse(raw).preload;
			if (preload == null)
				return null;
			for (field in Reflect.fields(preload))
				return existingPath(Paths.getPath(field, IMAGE));
		}
		catch (e:Dynamic) {}
		return null;
	}

	public static function songAudio(song:String):String
	{
		if (song == null || song.length == 0)
			return null;
		var id:String = Paths.formatToSongPath(song);
		return existingPath(Paths.getPath('$id/Inst.${Paths.SOUND_EXT}', SOUND, 'songs'));
	}

	static function stageJson(stage:String):String
	{
		var id:String = Paths.formatToSongPath(stage);
		var paths:Array<String> = [
			Paths.getPath('stages/$id.json', TEXT),
			'assets/base_game/shared/stages/$id.json',
			'assets/shared/stages/$id.json'
		];
		for (path in paths)
			if (readText(path) != null)
				return path;
		return paths[0];
	}

	static function existingPath(path:String):String
	{
		if (path == null)
			return null;
		#if sys
		return FileSystem.exists(path) ? path : null;
		#else
		return Assets.exists(path) ? path : null;
		#end
	}

	static function readText(path:String):String
	{
		if (path == null)
			return null;
		#if sys
		if (FileSystem.exists(path))
		{
			try
			{
				return File.getContent(path);
			}
			catch (e:Dynamic)
			{
				return null;
			}
		}
		#end
		return Assets.exists(path) ? Assets.getText(path) : null;
	}

	static function songId(args:Dynamic, context:AiContext):String
	{
		var named:String = str(args, 'song');
		if (named != null && named.length > 0)
			return named;
		if (context != null && context.songName != null && context.songName.length > 0)
			return context.songName;
		return context == null ? '' : context.song;
	}

	static function parseArgs(raw:String):Dynamic
	{
		if (raw == null || raw.length == 0)
			return {};
		try
		{
			return Json.parse(raw);
		}
		catch (e:Dynamic)
		{
			return {};
		}
	}

	static function str(obj:Dynamic, field:String):String
	{
		if (obj == null || !Reflect.hasField(obj, field) || Reflect.field(obj, field) == null)
			return null;
		return Std.string(Reflect.field(obj, field));
	}
}
