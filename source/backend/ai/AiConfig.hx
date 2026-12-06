package backend.ai;

import haxe.Json;

/**
 * API settings live in the local save, and in an optional ai-config.json
 * next to the game. That file is gitignored. The example file has an empty key.
 */
class AiConfig
{
	public static var baseUrl:String = 'https://api.openai.com/v1';
	public static var model:String = 'gpt-4o-mini';
	public static var apiKey:String = '';

	public static function load()
	{
		baseUrl = cleanUrl(ClientPrefs.data.aiBaseUrl);
		model = blank(ClientPrefs.data.aiModel, 'gpt-4o-mini');
		apiKey = ClientPrefs.data.aiApiKey == null ? '' : ClientPrefs.data.aiApiKey;
		#if sys
		if (FileSystem.exists('ai-config.json'))
		{
			try
			{
				var data:Dynamic = Json.parse(File.getContent('ai-config.json'));
				if (data.baseUrl != null && Std.string(data.baseUrl).length > 0)
					baseUrl = cleanUrl(Std.string(data.baseUrl));
				if (data.model != null && Std.string(data.model).length > 0)
					model = Std.string(data.model);
				if (data.apiKey != null && Std.string(data.apiKey).length > 0)
					apiKey = Std.string(data.apiKey);
			}
			catch (e:Dynamic)
			{
				trace('Could not read ai-config.json: $e');
			}
		}
		#end
	}

	public static function save(url:String, modelName:String, key:String)
	{
		ClientPrefs.data.aiBaseUrl = cleanUrl(url);
		ClientPrefs.data.aiModel = blank(modelName, 'gpt-4o-mini');
		ClientPrefs.data.aiApiKey = key == null ? '' : key;
		ClientPrefs.saveSettings();
		load();
	}

	public static function hasKey():Bool
	{
		return apiKey != null && apiKey.length > 0;
	}

	public static function endpoint():String
	{
		var url:String = cleanUrl(baseUrl);
		return url + '/chat/completions';
	}

	static function cleanUrl(url:String):String
	{
		var value:String = blank(url, 'https://api.openai.com/v1');
		while (StringTools.endsWith(value, '/'))
			value = value.substr(0, value.length - 1);
		return value;
	}

	static function blank(value:String, fallback:String):String
	{
		if (value == null || value.length == 0)
			return fallback;
		return value;
	}
}
