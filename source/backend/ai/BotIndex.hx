package backend.ai;

import haxe.Json;

typedef BotDef = {
	var id:String;
	var name:String;
	var avatar:String;
	var color:String;
	var system:String;
}

/**
 * Named assistants. Each one has its own system prompt.
 * A bots.json next to the game can replace an id or add another bot.
 */
class BotIndex
{
	public static function parse(raw:String):Array<BotDef>
	{
		var out:Array<BotDef> = [];
		if (raw == null || raw.length == 0)
			return out;
		var root:Dynamic = Json.parse(raw);
		var list:Array<Dynamic> = root == null ? null : cast root.bots;
		if (list == null)
			return out;
		for (item in list)
		{
			if (item == null || item.id == null)
				continue;
			out.push({
				id: Std.string(item.id),
				name: item.name == null ? Std.string(item.id) : Std.string(item.name),
				avatar: item.avatar == null ? '' : Std.string(item.avatar),
				color: item.color == null ? '6B4CFF' : Std.string(item.color),
				system: item.system == null ? '' : Std.string(item.system)
			});
		}
		return out;
	}

	public static function merge(base:Array<BotDef>, extra:Array<BotDef>):Array<BotDef>
	{
		var out:Array<BotDef> = base == null ? [] : base.copy();
		if (extra == null)
			return out;
		for (bot in extra)
		{
			var replaced:Bool = false;
			for (i in 0...out.length)
			{
				if (out[i].id == bot.id)
				{
					out[i] = bot;
					replaced = true;
					break;
				}
			}
			if (!replaced)
				out.push(bot);
		}
		return out;
	}

	public static function find(bots:Array<BotDef>, id:String):BotDef
	{
		if (bots == null || bots.length == 0)
			return null;
		if (id != null)
		{
			for (bot in bots)
				if (bot.id == id)
					return bot;
		}
		return bots[0];
	}

	public static function step(bots:Array<BotDef>, id:String, delta:Int):BotDef
	{
		if (bots == null || bots.length == 0)
			return null;
		var index:Int = 0;
		for (i in 0...bots.length)
			if (bots[i].id == id)
				index = i;
		var next:Int = index + delta;
		while (next < 0)
			next += bots.length;
		return bots[next % bots.length];
	}
}
