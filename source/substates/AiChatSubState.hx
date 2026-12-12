package substates;

import backend.ai.AiActions.AiContext;
import backend.ai.AiActions.AiLaunch;
import backend.ai.AiClient.AiToolCall;
import backend.ai.AiActions;
import backend.ai.AiClient;
import backend.ai.AiConfig;
import backend.Song;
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
	var title:FlxText;
	var avatar:FlxSprite;
	var letter:FlxText;
	var bot:backend.ai.BotIndex.BotDef;
	var lastUser:String = '';
	var lastAssistant:String = '';
	var pendingJson:String = '';
	var pendingKind:String = '';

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
		backend.ai.BotRegistry.load();
		bot = backend.ai.BotRegistry.current();

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xF0101018);
		bg.scrollFactor.set();
		add(bg);

		avatar = new FlxSprite(16, 58);
		add(avatar);
		applyAvatar();

		title = new FlxText(76, 62, FlxG.width - 280, bot.name, 28);
		title.setFormat(Paths.font('vcr.ttf'), 28, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		title.scrollFactor.set();
		add(title);

		var prev:PsychUIButton = new PsychUIButton(FlxG.width - 210, 64, 'Prev', function() changeBot(-1), 90, 28);
		add(prev);
		var next:PsychUIButton = new PsychUIButton(FlxG.width - 110, 64, 'Next', function() changeBot(1), 90, 28);
		add(next);

		log = new FlxText(20, 104, FlxG.width - 40, '', 16);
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

		say('System', 'Talking to ${bot.name}. /tools lists programs. /help explains setup. [ and ] rate the last answer when training logs are on. S saves validated JSON.');
		super.create();
	}

	function ToolLoad()
	{
		backend.ai.ToolRegistry.load();
	}

	function applyAvatar()
	{
		if (letter != null)
		{
			remove(letter, true);
			letter = null;
		}
		var color:FlxColor = botColor(bot.color);
		var image:String = bot.avatar;
		if (image != null && image.length > 0 && Paths.fileExists('images/$image.png', IMAGE))
		{
			avatar.loadGraphic(Paths.image(image));
			avatar.setGraphicSize(48, 48);
			avatar.updateHitbox();
		}
		else
		{
			avatar.makeGraphic(48, 48, color);
			letter = new FlxText(avatar.x, avatar.y + 8, 48, bot.name.substr(0, 1), 24);
			letter.setFormat(Paths.font('vcr.ttf'), 24, FlxColor.WHITE, CENTER);
			letter.scrollFactor.set();
			add(letter);
		}
	}

	function botColor(hex:String):FlxColor
	{
		if (hex == null || hex.length == 0)
			return 0xFF6B4CFF;
		var text:String = StringTools.startsWith(hex, '0x') ? hex : '0xFF' + hex;
		var parsed:Null<Int> = Std.parseInt(text);
		return parsed == null ? 0xFF6B4CFF : parsed;
	}

	function changeBot(delta:Int)
	{
		if (busy || pending != null)
			return;
		var next:backend.ai.BotIndex.BotDef = backend.ai.BotIndex.step(backend.ai.BotRegistry.bots, bot.id, delta);
		if (next == null || next.id == bot.id)
			return;
		bot = backend.ai.BotRegistry.select(next.id);
		title.text = bot.name;
		applyAvatar();
		messages = [];
		lines = [];
		say('System', 'Talking to ${bot.name}.');
	}

	function statusLine():String
	{
		var key:String = AiConfig.keyFromEnv ? 'XAI_API_KEY' : (AiConfig.hasKey() ? 'key set' : 'no API key');
		#if desktop
		return '${bot.name}  ·  ${AiConfig.model}  ·  $key  ·  ESC close';
		#else
		return '${bot.name}  ·  chat only in the browser  ·  $key  ·  ESC close';
		#end
	}

	function noteAssistant(text:String)
	{
		lastAssistant = text;
		say('Assistant', text);
		reviewJson(text);
	}

	function reviewJson(text:String)
	{
		pendingJson = '';
		pendingKind = '';
		for (block in backend.ai.JsonShape.fenced(text))
		{
			var check:backend.ai.JsonShape.JsonCheck = backend.ai.JsonShape.check(block);
			if (!check.ok)
			{
				say('Check', check.error);
				continue;
			}
			if (check.kind == 'chart')
			{
				try
				{
					Song.parseJSON(block, 'ai-chat', 'psych_v1');
				}
				catch (e:Dynamic)
				{
					say('Check', 'Song.parseJSON rejected that chart.');
					continue;
				}
			}
			pendingJson = block;
			pendingKind = check.kind;
			say('Check', 'Valid ' + check.kind + ' JSON. Press S to save it under exports/ai/.');
			return;
		}
	}

	function savePendingJson()
	{
		if (pendingJson.length == 0)
			return;
		#if !sys
		say('Check', 'Saving generated files needs the desktop build.');
		#else
		try
		{
			if (!sys.FileSystem.exists('exports'))
				sys.FileSystem.createDirectory('exports');
			if (!sys.FileSystem.exists('exports/ai'))
				sys.FileSystem.createDirectory('exports/ai');
			var path:String = 'exports/ai/' + pendingKind + '-' + Date.now().getTime() + '.json';
			sys.io.File.saveContent(path, pendingJson);
			say('Check', 'Saved ' + path);
			pendingJson = '';
		}
		catch (e:Dynamic)
		{
			say('Check', 'Could not save the JSON.');
		}
		#end
	}

	function rateLast(rating:String)
	{
		if (lastUser.length == 0 || lastAssistant.length == 0)
			return;
		say('Training', backend.ai.TrainingLog.save(bot.name, AiConfig.model, lastUser, lastAssistant, rating));
	}

	function say(who:String, text:String)
	{
		lines.push(who + ': ' + text);
		if (lines.length > 80)
			lines.shift();
		log.text = lines.join('\n\n');
		scroll = Math.min(0, 520 - log.height);
		log.y = 104 + scroll;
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
		lastUser = text;
		say('You', text);
		request();
	}

	function request()
	{
		busy = true;
		status.text = 'Waiting for the provider...';
		var knowledge:String = backend.ai.KnowledgePack.retrieve(lastUser, 4);
		var persona:String = AiActions.systemPrompt(context, backend.ai.BotRegistry.current().system);
		if (knowledge.length > 0)
			persona += '\n\n' + knowledge;
		var payload:Array<Dynamic> = [{role: 'system', content: persona}];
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
					noteAssistant(text);
				}
				return;
			}
			var call:AiToolCall = calls[0];
			if (text != null && text.length > 0)
				noteAssistant(text);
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
			log.y = 104 + scroll;
		}
		if (FlxG.keys.justPressed.ESCAPE && PsychUIInputText.focusOn == null)
			close();
		else if (PsychUIInputText.focusOn == null && FlxG.keys.justPressed.S)
			savePendingJson();
		else if (PsychUIInputText.focusOn == null && FlxG.keys.justPressed.LBRACKET)
			rateLast('up');
		else if (PsychUIInputText.focusOn == null && FlxG.keys.justPressed.RBRACKET)
			rateLast('down');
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
