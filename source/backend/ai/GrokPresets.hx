package backend.ai;

/**
 * xAI Grok defaults, checked against the official docs:
 * https://docs.grok.com/developers/models
 * https://docs.grok.com/developers/quickstart
 * https://docs.grok.com/developers/rest-api-reference/inference
 *
 * OpenAI-compatible chat completions are POST {BASE_URL}/chat/completions,
 * and the documented client base URL is https://api.x.ai/v1.
 * grok-4.7 is the chat model the docs tell you to use.
 * The other ids are text models on that same models page, not image or voice models.
 */
class GrokPresets
{
	public static inline var BASE_URL:String = 'https://api.x.ai/v1';
	public static inline var DEFAULT_MODEL:String = 'grok-4.7';
	public static inline var KEY_ENV:String = 'XAI_API_KEY';

	public static final models:Array<String> = [
		'grok-4.7',
		'grok-4.6',
		'grok-4.5',
		'grok-4.3',
		'grok-4.20-0309-reasoning',
		'grok-4.20-0309-non-reasoning'
	];

	public static function isXai(url:String):Bool
	{
		if (url == null)
			return false;
		return url.indexOf('api.x.ai') >= 0;
	}
}
