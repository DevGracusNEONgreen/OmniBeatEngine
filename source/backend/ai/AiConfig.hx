package backend.ai;

import haxe.Json;

/**
 * API settings live in the local save, and in an optional ai-config.json
 * next to the game. That file is gitignored. The example file has an empty key.
 */
class AiConfig
{
	public static var baseUrl:String = GrokPresets.BASE_URL;
	public static var model:String = GrokPresets.DEFAULT_MODEL;
	public static var apiKey:String = '';
	public static var keyFromEnv:Bool = false;

	public static function load()
	{
		baseUrl = cleanUrl(ClientPrefs.data.aiBaseUrl);
		model = blank(ClientPrefs.data.aiModel, GrokPresets.DEFAULT_MODEL);
		apiKey = ClientPrefs.data.aiApiKey == null ? '' : ClientPrefs.data.aiApiKey;
		keyFromEnv = false;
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
		if ((apiKey == null || apiKey.length == 0) && GrokPresets.isXai(baseUrl))
		{
			var env:String = Sys.getEnv(GrokPresets.KEY_ENV);
			if (env != null && env.length > 0)
			{
				apiKey = env;
				keyFromEnv = true;
			}
		}
		#end
	}

	public static function save(url:String, modelName:String, key:String)
	{
		ClientPrefs.data.aiBaseUrl = cleanUrl(url);
		ClientPrefs.data.aiModel = blank(modelName, GrokPresets.DEFAULT_MODEL);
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
		var value:String = blank(url, GrokPresets.BASE_URL);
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
