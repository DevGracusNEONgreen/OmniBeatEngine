package substates;

import backend.ai.AiActions.AiContext;
import backend.ai.AiActions.AiLaunch;
import backend.ai.AiClient.AiToolCall;
import backend.ai.AiActions;
import backend.ai.AiClient;
import backend.ai.AiConfig;
import backend.ui.PsychUIButton;
import backend.ui.PsychUIInputText;

class AiChatSubState extends MusicBeatSubstate
{
	var context:AiContext;
	var log:FlxText;
	var status:FlxText;
	var input:PsychUIInputText;
	var confirmText:FlxText;
	var messages:Array<Dynamic> = [];
	var lines:Array<String> = [];
	var busy:Bool = false;
	var scroll:Float = 0;
	var pending:AiToolCall;
	var pendingLaunch:AiLaunch;
	var savedUpdate:Bool = true;

	public function new(context:AiContext)
	{
		super();
		this.context = context == null ? {song: '', songName: '', character: '', stage: ''} : context;
	}

	override function create()
	{
		savedUpdate = FlxG.state.persistentUpdate;
		FlxG.state.persistentUpdate = false;
		AiConfig.load();
		ToolLoad();

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xF0101018);
		bg.scrollFactor.set();
		add(bg);

		var title:FlxText = new FlxText(16, 12, FlxG.width - 32, 'AI CHAT', 28);
		title.setFormat(Paths.font('vcr.ttf'), 28, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		title.scrollFactor.set();
		add(title);

		log = new FlxText(20, 56, FlxG.width - 40, '', 16);
		log.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, LEFT);
		log.scrollFactor.set();
		add(log);

		var bar:FlxSprite = new FlxSprite(0, FlxG.height - 92).makeGraphic(FlxG.width, 92, 0xFF1A1A22);
		bar.scrollFactor.set();
		add(bar);

		status = new FlxText(16, FlxG.height - 88, FlxG.width - 32, statusLine(), 14);
		status.setFormat(Paths.font('vcr.ttf'), 14, FlxColor.WHITE, LEFT);
		status.scrollFactor.set();
		add(status);

		input = new PsychUIInputText(16, FlxG.height - 58, Std.int(FlxG.width - 180), '', 16);
		add(input);

		var send:PsychUIButton = new PsychUIButton(FlxG.width - 150, FlxG.height - 58, 'Send', onSend, 120, 28);
		add(send);

		confirmText = new FlxText(16, FlxG.height - 150, FlxG.width - 32, '', 16);
		confirmText.setFormat(Paths.font('vcr.ttf'), 16, 0xFFFFFF88, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		confirmText.scrollFactor.set();
		confirmText.visible = false;
		add(confirmText);

		var launch:PsychUIButton = new PsychUIButton(16, FlxG.height - 128, 'Launch', onConfirm, 120, 28);
		launch.visible = false;
		launch.ID = 1;
		add(launch);
		var cancel:PsychUIButton = new PsychUIButton(150, FlxG.height - 128, 'Cancel', onCancel, 120, 28);
		cancel.visible = false;
		cancel.ID = 2;
		add(cancel);

		say('System', 'Ask about the chart or art. /tools lists programs. /help explains setup. Launches always ask first.');
		super.create();
	}

	function ToolLoad()
	{
		backend.ai.ToolRegistry.load();
	}

	function statusLine():String
	{
		var key:String = AiConfig.hasKey() ? 'key set' : 'no API key';
		#if desktop
		return 'Options → AI Chat  ·  $key  ·  model ${AiConfig.model}  ·  ESC close';
		#else
		return 'Chat only. Launching programs needs the desktop build.  ·  $key  ·  ESC close';
		#end
	}

	function say(who:String, text:String)
	{
		lines.push(who + ': ' + text);
		if (lines.length > 80)
			lines.shift();
		log.text = lines.join('\n\n');
		scroll = Math.min(0, 520 - log.height);
		log.y = 56 + scroll;
	}

	function onSend()
	{
		if (busy || pending != null)
			return;
		var text:String = input.text == null ? '' : input.text.trim();
		if (text.length == 0)
			return;
		input.text = '';
		if (StringTools.startsWith(text, '/tools'))
		{
			var query:String = text.substr(6).trim();
			say('Tools', AiActions.runReadOnly('search_tools', '{"query":' + haxe.Json.stringify(query) + '}'));
			return;
		}
		if (text == '/help')
		{
			say('Help', 'Set the base URL, model, and API key in Options → AI Chat, or in ai-config.json (see ai-config.example.json). Do not commit the key. Programs live in tools.json. F3 opens this chat in the chart and character editors.');
			return;
		}
		AiConfig.load();
		if (!AiConfig.hasKey())
		{
			say('System', 'No API key. Add one in Options → AI Chat, or in ai-config.json.');
			return;
		}
		messages.push({role: 'user', content: text});
		say('You', text);
		request();
	}

	function request()
	{
		busy = true;
		status.text = 'Waiting for the provider...';
		var payload:Array<Dynamic> = [{role: 'system', content: AiActions.systemPrompt(context)}];
		for (message in messages)
			payload.push(message);
		AiClient.complete(payload, function(calls:Array<AiToolCall>, text:String)
		{
			busy = false;
			status.text = statusLine();
			if (calls == null || calls.length == 0)
			{
				if (text != null && text.length > 0)
				{
					messages.push({role: 'assistant', content: text});
					say('Assistant', text);
				}
				return;
			}
			var call:AiToolCall = calls[0];
			if (text != null && text.length > 0)
				say('Assistant', text);
			messages.push({role: 'assistant', content: text == null ? '' : text, tool_calls: [toolCallJson(call)]});
			if (call.name == 'search_tools')
			{
				var result:String = AiActions.runReadOnly(call.name, call.arguments);
				messages.push({role: 'tool', tool_call_id: call.id, content: result});
				say('Tools', result);
				request();
				return;
			}
			var prepared = AiActions.prepare(call.name, call.arguments, context);
			if (prepared.error != null)
			{
				messages.push({role: 'tool', tool_call_id: call.id, content: prepared.error});
				say('System', prepared.error);
				request();
				return;
			}
			if (prepared.launch == null)
			{
				messages.push({role: 'tool', tool_call_id: call.id, content: prepared.result});
				say('System', prepared.result);
				request();
				return;
			}
			pending = call;
			pendingLaunch = prepared.launch;
			confirmText.text = 'Launch this program?\n' + prepared.launch.summary;
			confirmText.visible = true;
			showConfirm(true);
		}, function(err:String)
		{
			busy = false;
			status.text = statusLine();
			say('System', err);
		});
	}

	function toolCallJson(call:AiToolCall):Dynamic
	{
		return {
			id: call.id,
			type: 'function',
			"function": {name: call.name, arguments: call.arguments}
		};
	}

	function onConfirm()
	{
		if (pending == null || pendingLaunch == null)
			return;
		var result:String = AiActions.launch(pendingLaunch);
		finishPending(result);
	}

	function onCancel()
	{
		if (pending == null)
			return;
		finishPending('The player cancelled the launch.');
	}

	function finishPending(result:String)
	{
		var call:AiToolCall = pending;
		pending = null;
		pendingLaunch = null;
		confirmText.visible = false;
		showConfirm(false);
		messages.push({role: 'tool', tool_call_id: call.id, content: result});
		say('System', result);
		request();
	}

	function showConfirm(show:Bool)
	{
		for (member in members)
		{
			var button:PsychUIButton = Std.downcast(member, PsychUIButton);
			if (button != null && (button.ID == 1 || button.ID == 2))
				button.visible = show;
		}
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (FlxG.mouse.wheel != 0)
		{
			scroll += FlxG.mouse.wheel * 36;
			scroll = Math.min(0, Math.max(520 - log.height, scroll));
			log.y = 56 + scroll;
		}
		if (FlxG.keys.justPressed.ESCAPE && PsychUIInputText.focusOn == null)
			close();
		else if (FlxG.keys.justPressed.ENTER && PsychUIInputText.focusOn != null && pending == null)
			onSend();
	}

	override function destroy()
	{
		if (FlxG.state != null)
			FlxG.state.persistentUpdate = savedUpdate;
		super.destroy();
	}
}
