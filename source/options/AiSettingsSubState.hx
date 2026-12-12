package options;

import backend.ai.AiConfig;
import backend.ai.GrokPresets;
import backend.ui.PsychUIButton;
import backend.ui.PsychUIInputText;

class AiSettingsSubState extends MusicBeatSubstate
{
	var urlInput:PsychUIInputText;
	var modelInput:PsychUIInputText;
	var keyInput:PsychUIInputText;

	override function create()
	{
		AiConfig.load();
		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xF0101018);
		bg.scrollFactor.set();
		add(bg);

		var title:FlxText = new FlxText(40, 40, FlxG.width - 80, 'GROK BOT', 32);
		title.setFormat(Paths.font('vcr.ttf'), 32, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(title);

		var note:FlxText = new FlxText(40, 84, FlxG.width - 80, 'Default provider is xAI Grok at ${GrokPresets.BASE_URL}, model ${GrokPresets.DEFAULT_MODEL}. Chat completions stay OpenAI-compatible, so another base URL still works. Leave the key blank to use the XAI_API_KEY environment variable for api.x.ai, or ai-config.json. Do not commit a real key.', 16);
		note.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, LEFT);
		add(note);

		addLabel(40, 150, 'Base URL');
		urlInput = new PsychUIInputText(40, 176, 700, AiConfig.baseUrl, 16);
		add(urlInput);

		addLabel(40, 220, 'Model');
		modelInput = new PsychUIInputText(40, 246, 420, AiConfig.model, 16);
		add(modelInput);
		var x:Float = 480;
		var y:Float = 246;
		for (preset in GrokPresets.models)
		{
			var choice:String = preset;
			var button:PsychUIButton = new PsychUIButton(x, y, choice, function() modelInput.text = choice, 250, 24);
			add(button);
			y += 28;
		}

		addLabel(40, 430, 'API key');
		var shownKey:String = AiConfig.keyFromEnv ? '' : AiConfig.apiKey;
		keyInput = new PsychUIInputText(40, 456, 700, shownKey, 16);
		add(keyInput);
		if (AiConfig.keyFromEnv)
			addLabel(40, 490, 'XAI_API_KEY is set and will be used while this key box is empty.');

		addLabel(40, 520, 'Save training chats');
		var train:PsychUIButton = new PsychUIButton(40, 546, ClientPrefs.data.aiSaveSessions ? 'On' : 'Off', toggleTraining, 140, 28);
		train.ID = 7;
		add(train);

		var save:PsychUIButton = new PsychUIButton(40, 590, 'Save', onSave, 140, 32);
		add(save);
		super.create();
	}

	function addLabel(x:Float, y:Float, text:String)
	{
		var label:FlxText = new FlxText(x, y, 400, text, 16);
		label.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, LEFT);
		add(label);
	}

	function toggleTraining()
	{
		ClientPrefs.data.aiSaveSessions = !ClientPrefs.data.aiSaveSessions;
		for (member in members)
		{
			var button:PsychUIButton = Std.downcast(member, PsychUIButton);
			if (button != null && button.ID == 7)
				button.text.text = ClientPrefs.data.aiSaveSessions ? 'On' : 'Off';
		}
	}

	function onSave()
	{
		AiConfig.save(urlInput.text, modelInput.text, keyInput.text);
		close();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (FlxG.keys.justPressed.ESCAPE && PsychUIInputText.focusOn == null)
			close();
	}
}
