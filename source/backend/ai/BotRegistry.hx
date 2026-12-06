package backend.ai;

import backend.ai.BotIndex.BotDef;
import openfl.utils.Assets;

class BotRegistry
{
	public static var bots:Array<BotDef> = [];

	public static function load():Array<BotDef>
	{
		var presets:Array<BotDef> = [];
		var embedded:String = readEmbedded();
		if (embedded != null)
			presets = BotIndex.parse(embedded);
		if (presets.length == 0)
			presets = fallback();
		var extra:Array<BotDef> = [];
		#if sys
		if (FileSystem.exists('bots.json'))
		{
			try
			{
				extra = BotIndex.parse(File.getContent('bots.json'));
			}
			catch (e:Dynamic)
			{
				trace('Could not read bots.json: $e');
			}
		}
		#end
		bots = BotIndex.merge(presets, extra);
		return bots;
	}

	public static function current():BotDef
	{
		if (bots.length == 0)
			load();
		return BotIndex.find(bots, ClientPrefs.data.aiBot);
	}

	public static function select(id:String):BotDef
	{
		if (bots.length == 0)
			load();
		var bot:BotDef = BotIndex.find(bots, id);
		if (bot != null)
		{
			ClientPrefs.data.aiBot = bot.id;
			ClientPrefs.saveSettings();
		}
		return bot;
	}

	static function readEmbedded():String
	{
		var path:String = Paths.getPath('data/ai-bots.json', TEXT, null, false);
		#if sys
		if (FileSystem.exists(path))
			return File.getContent(path);
		#end
		return Assets.exists(path) ? Assets.getText(path) : null;
	}

	static function fallback():Array<BotDef>
	{
		return [{
			id: 'grok',
			name: 'Grok Bot',
			avatar: '',
			color: '6B4CFF',
			system: 'You are Grok Bot, the helper inside OmniBeat Engine.'
		}];
	}
}
