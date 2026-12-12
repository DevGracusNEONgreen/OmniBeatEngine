package backend.ai;

import haxe.Json;
import openfl.utils.AssetType;
import openfl.utils.Assets;

typedef KnowledgeChunk = {
	var id:String;
	var title:String;
	var text:String;
}

class KnowledgePack
{
	public static var version:Int = 0;
	static var chunks:Array<KnowledgeChunk> = null;

	public static function load():Array<KnowledgeChunk>
	{
		if (chunks != null)
			return chunks;
		chunks = [];
		var raw:String = readPack();
		if (raw == null)
			return chunks;
		try
		{
			var data:Dynamic = Json.parse(raw);
			version = data.version == null ? 0 : Std.int(data.version);
			var list:Array<Dynamic> = cast data.chunks;
			if (list != null)
			{
				for (item in list)
				{
					if (item == null || item.text == null)
						continue;
					chunks.push({
						id: item.id == null ? '' : Std.string(item.id),
						title: item.title == null ? '' : Std.string(item.title),
						text: Std.string(item.text)
					});
				}
			}
		}
		catch (e:Dynamic)
		{
			trace('Knowledge pack failed to load: $e');
		}
		return chunks;
	}

	public static function retrieve(query:String, k:Int = 4):String
	{
		var docs:Array<KnowledgeChunk> = load();
		if (docs.length == 0)
			return '';
		var texts:Array<String> = [];
		for (chunk in docs)
			texts.push(chunk.title + ' ' + chunk.text);
		var indexes:Array<Int> = Bm25.top(texts, query, k);
		if (indexes.length == 0)
			return '';
		var blocks:Array<String> = ['FNF knowledge pack v$version. Use this instead of guessing file formats.'];
		for (index in indexes)
			blocks.push(docs[index].title + ': ' + docs[index].text);
		return blocks.join('\n');
	}

	static function readPack():String
	{
		var path:String = Paths.getPath('data/knowledge/pack.json', TEXT, null, false);
		#if sys
		if (FileSystem.exists(path))
			return File.getContent(path);
		#end
		return Assets.exists(path) ? Assets.getText(path) : null;
	}
}
