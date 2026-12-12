package backend.ai;

import backend.ai.ToolIndex.ToolDef;
import haxe.Json;
import openfl.utils.Assets;

/**
 * Loads the built-in program list and an optional tools.json next to the game.
 * tools.json entries with the same id replace the preset. New ids are added.
 */
class ToolRegistry
{
	public static var tools:Array<ToolDef> = [];

	public static function load():Array<ToolDef>
	{
		var presets:Array<ToolDef> = [];
		var embedded:String = readEmbedded();
		if (embedded != null)
			presets = ToolIndex.parse(embedded);
		var extra:Array<ToolDef> = [];
		#if sys
		if (FileSystem.exists('tools.json'))
		{
			try
			{
				extra = ToolIndex.parse(File.getContent('tools.json'));
			}
			catch (e:Dynamic)
			{
				trace('Could not read tools.json: $e');
			}
		}
		#end
		tools = ToolIndex.merge(presets, extra);
		return tools;
	}

	public static function search(query:String, category:String, limit:Int = 30):Array<ToolDef>
	{
		if (tools.length == 0)
			load();
		return ToolIndex.search(tools, query, category, limit);
	}

	public static function find(id:String):ToolDef
	{
		if (tools.length == 0)
			load();
		return ToolIndex.find(tools, id);
	}

	public static function resolve(tool:ToolDef):String
	{
		#if !sys
		return null;
		#else
		if (tool == null)
			return null;
		var paths:Array<String> = [];
		for (path in ToolIndex.candidates(tool, os()))
			paths.push(ToolIndex.expandEnv(path, Sys.getEnv));
		var found:String = ToolIndex.firstExisting(paths, FileSystem.exists);
		if (found != null)
			return found;
		return ToolIndex.firstExisting(pathSearch(paths), FileSystem.exists);
		#end
	}

	#if sys
	static function pathSearch(paths:Array<String>):Array<String>
	{
		var out:Array<String> = [];
		var pathEnv:String = Sys.getEnv('PATH');
		if (pathEnv == null)
			return out;
		var sep:String = #if windows ';' #else ':' #end;
		var slash:String = #if windows '\\' #else '/' #end;
		for (path in paths)
		{
			if (path == null || path.indexOf('/') >= 0 || path.indexOf('\\') >= 0)
				continue;
			for (dir in pathEnv.split(sep))
			{
				if (dir.length == 0)
					continue;
				out.push(dir + slash + path);
				#if windows
				if (!StringTools.endsWith(path.toLowerCase(), '.exe'))
					out.push(dir + slash + path + '.exe');
				#end
			}
		}
		return out;
	}
	#end

	public static function os():String
	{
		#if windows
		return 'windows';
		#elseif mac
		return 'mac';
		#else
		return 'linux';
		#end
	}

	static function readEmbedded():String
	{
		var path:String = Paths.getPath('data/ai-tools.json', TEXT, null, false);
		#if sys
		if (FileSystem.exists(path))
			return File.getContent(path);
		#end
		return Assets.exists(path) ? Assets.getText(path) : null;
	}
}
