package backend.ai;

import haxe.Http;
import haxe.Json;

typedef AiToolCall = {
	var id:String;
	var name:String;
	var arguments:String;
}

/**
 * OpenAI-compatible chat completions. The API key is sent as a header and is not traced.
 */
class AiClient
{
	public static function complete(messages:Array<Dynamic>, onOk:Array<AiToolCall>->String->Void, onErr:String->Void)
	{
		AiConfig.load();
		if (!AiConfig.hasKey())
		{
			onErr('No API key. Add one in Options → AI Chat, or in ai-config.json next to the game.');
			return;
		}
		var body:Dynamic = {
			model: AiConfig.model,
			messages: messages,
			tools: toolSchema(),
			tool_choice: 'auto'
		};
		var http:Http = new Http(AiConfig.endpoint());
		http.setHeader('Content-Type', 'application/json');
		http.setHeader('Authorization', 'Bearer ' + AiConfig.apiKey);
		http.onData = function(data:String)
		{
			try
			{
				var parsed:Dynamic = Json.parse(data);
				if (parsed.error != null)
				{
					var message:String = parsed.error.message != null ? Std.string(parsed.error.message) : 'The provider rejected the request.';
					onErr(message);
					return;
				}
				var message:Dynamic = parsed.choices[0].message;
				var text:String = message.content == null ? '' : Std.string(message.content);
				var calls:Array<AiToolCall> = [];
				if (message.tool_calls != null)
				{
					for (call in (cast message.tool_calls:Array<Dynamic>))
					{
						if (call == null || call.function == null)
							continue;
						calls.push({
							id: call.id == null ? '' : Std.string(call.id),
							name: Std.string(call.function.name),
							arguments: call.function.arguments == null ? '{}' : Std.string(call.function.arguments)
						});
					}
				}
				onOk(calls, text);
			}
			catch (e:Dynamic)
			{
				onErr('Could not read the provider response.');
			}
		};
		http.onError = function(err:String)
		{
			var message:String = err == null || err.length == 0 ? 'Network error.' : err;
			#if html5
			message += ' Browsers usually block a direct call to the provider (CORS). Use the desktop build for the API.';
			#end
			onErr(message);
		};
		http.setPostData(Json.stringify(body));
		try
		{
			http.request(true);
		}
		catch (e:Dynamic)
		{
			onErr('Could not reach the provider.');
		}
	}

	public static function toolSchema():Array<Dynamic>
	{
		return [
			fn('search_tools', 'Search the local program registry. Use this before launching anything. Results are capped.', {
				query: {type: 'string'},
				category: {type: 'string', description: 'graphics, audio, or all'}
			}, []),
			fn('open_program', 'Ask to launch a registered program. The player must confirm. tool is an id from search_tools. file is optional.', {
				tool: {type: 'string'},
				file: {type: 'string'}
			}, ['tool']),
			fn('open_character_sprite', 'Ask to open a character sprite sheet in a graphics program. The player must confirm.', {
				character: {type: 'string'},
				tool: {type: 'string'}
			}, ['character', 'tool']),
			fn('open_stage_sprite', 'Ask to open a stage image in a graphics program. image is optional and defaults to the first preloaded image.', {
				stage: {type: 'string'},
				tool: {type: 'string'},
				image: {type: 'string'}
			}, ['stage', 'tool']),
			fn('open_song_audio', 'Ask to open a song instrumental in an audio program such as FL Studio. The player must confirm. FL Studio will only open the file. It cannot be remote-controlled.', {
				song: {type: 'string'},
				tool: {type: 'string'}
			}, ['tool']),
			fn('export_chart_midi', 'Write the current or named chart to a MIDI file. Set openIn to fl-studio to ask the player to open that file. FL Studio has no remote-control API beyond opening the file.', {
				song: {type: 'string'},
				openIn: {type: 'string'}
			}, [])
		];
	}

	static function fn(name:String, description:String, properties:Dynamic, required:Array<String>):Dynamic
	{
		return {
			type: 'function',
			"function": {
				name: name,
				description: description,
				parameters: {
					type: 'object',
					properties: properties,
					required: required
				}
			}
		};
	}
}
