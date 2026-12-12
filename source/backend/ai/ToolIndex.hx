package backend.ai;

import haxe.Json;

typedef ToolDef = {
	var id:String;
	var name:String;
	var category:String;
	var args:Array<String>;
	var windows:Array<String>;
	var linux:Array<String>;
	var mac:Array<String>;
}

/**
 * Data-driven program list. Search and path picking do not touch the disk,
 * so a registry of hundreds of tools stays cheap and testable.
 */
class ToolIndex
{
	public static function parse(raw:String):Array<ToolDef>
	{
		var out:Array<ToolDef> = [];
		if (raw == null || raw.length == 0)
			return out;
		var root:Dynamic = Json.parse(raw);
		var list:Array<Dynamic> = root == null ? null : cast root.tools;
		if (list == null && Std.isOfType(root, Array))
			list = cast root;
		if (list == null)
			return out;
		for (item in list)
		{
			if (item == null || item.id == null)
				continue;
			out.push({
				id: Std.string(item.id),
				name: item.name == null ? Std.string(item.id) : Std.string(item.name),
				category: item.category == null ? 'other' : Std.string(item.category),
				args: strings(item.args),
				windows: strings(item.windows),
				linux: strings(item.linux),
				mac: strings(item.mac)
			});
		}
		return out;
	}

	/** Extra entries replace presets that share an id and are appended otherwise. */
	public static function merge(base:Array<ToolDef>, extra:Array<ToolDef>):Array<ToolDef>
	{
		var out:Array<ToolDef> = base == null ? [] : base.copy();
		if (extra == null)
			return out;
		for (tool in extra)
		{
			var replaced:Bool = false;
			for (i in 0...out.length)
			{
				if (out[i].id == tool.id)
				{
					out[i] = tool;
					replaced = true;
					break;
				}
			}
			if (!replaced)
				out.push(tool);
		}
		return out;
	}

	public static function search(tools:Array<ToolDef>, query:String, category:String, limit:Int):Array<ToolDef>
	{
		if (limit < 1)
			limit = 1;
		var q:String = query == null ? '' : query.toLowerCase();
		var cat:String = category == null ? '' : category.toLowerCase();
		if (cat == 'all')
			cat = '';
		var out:Array<ToolDef> = [];
		if (tools == null)
			return out;
		for (tool in tools)
		{
			if (cat.length > 0 && tool.category.toLowerCase() != cat)
				continue;
			if (q.length > 0)
			{
				var hay:String = (tool.id + ' ' + tool.name + ' ' + tool.category).toLowerCase();
				if (hay.indexOf(q) < 0)
					continue;
			}
			out.push(tool);
			if (out.length >= limit)
				break;
		}
		return out;
	}

	public static function find(tools:Array<ToolDef>, id:String):ToolDef
	{
		if (tools == null || id == null)
			return null;
		var want:String = id.toLowerCase();
		for (tool in tools)
			if (tool.id.toLowerCase() == want || tool.name.toLowerCase() == want)
				return tool;
		return null;
	}

	public static function candidates(tool:ToolDef, os:String):Array<String>
	{
		if (tool == null)
			return [];
		return switch (os)
		{
			case 'windows': tool.windows;
			case 'mac': tool.mac;
			default: tool.linux;
		}
	}

	public static function expandEnv(path:String, env:String->String):String
	{
		if (path == null)
			return '';
		if (env == null)
			env = function(_) return null;
		var out:String = '';
		var i:Int = 0;
		while (i < path.length)
		{
			if (path.charAt(i) == '%' )
			{
				var end:Int = path.indexOf('%', i + 1);
				if (end > i + 1)
				{
					var value:String = env(path.substring(i + 1, end));
					out += value == null ? '' : value;
					i = end + 1;
					continue;
				}
			}
			if (path.charAt(i) == '$' && i + 1 < path.length && path.charAt(i + 1) == '{')
			{
				var end:Int = path.indexOf('}', i + 2);
				if (end > i + 2)
				{
					var value:String = env(path.substring(i + 2, end));
					out += value == null ? '' : value;
					i = end + 1;
					continue;
				}
			}
			out += path.charAt(i);
			i++;
		}
		return out;
	}

	public static function firstExisting(paths:Array<String>, exists:String->Bool):String
	{
		if (paths == null || exists == null)
			return null;
		for (path in paths)
			if (path != null && path.length > 0 && exists(path))
				return path;
		return null;
	}

	public static function substitute(args:Array<String>, file:String):Array<String>
	{
		var out:Array<String> = [];
		if (args == null)
			return out;
		for (arg in args)
		{
			if (arg == null)
				continue;
			if (arg.indexOf('{file}') >= 0)
			{
				if (file == null || file.length == 0)
					continue;
				out.push(splitJoin(arg, '{file}', file));
			}
			else
				out.push(arg);
		}
		return out;
	}

	/** True when `file` is `root` or a child of it. Both paths use forward slashes. */
	public static function isInside(root:String, file:String):Bool
	{
		var base:String = slash(root);
		var child:String = slash(file);
		if (base.length == 0 || child.length == 0)
			return false;
		if (base.charAt(base.length - 1) != '/')
			base += '/';
		return child == base.substr(0, base.length - 1) || child.indexOf(base) == 0;
	}

	static function slash(path:String):String
	{
		if (path == null)
			return '';
		return path.split('\\').join('/');
	}

	static function splitJoin(text:String, token:String, value:String):String
	{
		return text.split(token).join(value);
	}

	static function strings(value:Dynamic):Array<String>
	{
		var out:Array<String> = [];
		if (value == null)
			return out;
		if (Std.isOfType(value, String))
		{
			out.push(Std.string(value));
			return out;
		}
		var list:Array<Dynamic> = cast value;
		for (item in list)
			if (item != null)
				out.push(Std.string(item));
		return out;
	}
}
