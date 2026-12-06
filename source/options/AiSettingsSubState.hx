package options;

import backend.ai.AiConfig;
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

		var title:FlxText = new FlxText(40, 40, FlxG.width - 80, 'AI CHAT', 32);
		title.setFormat(Paths.font('vcr.ttf'), 32, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(title);

		var note:FlxText = new FlxText(40, 90, FlxG.width - 80, 'OpenAI-compatible chat completions. Leave the key blank to use ai-config.json. Do not commit a real key.', 16);
		note.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, LEFT);
		add(note);

		addLabel(40, 150, 'Base URL');
		urlInput = new PsychUIInputText(40, 176, 700, AiConfig.baseUrl, 16);
		add(urlInput);

		addLabel(40, 230, 'Model');
		modelInput = new PsychUIInputText(40, 256, 400, AiConfig.model, 16);
		add(modelInput);

		addLabel(40, 310, 'API key');
		keyInput = new PsychUIInputText(40, 336, 700, AiConfig.apiKey, 16);
		add(keyInput);

		var save:PsychUIButton = new PsychUIButton(40, 400, 'Save', onSave, 140, 32);
		add(save);
		super.create();
	}

	function addLabel(x:Float, y:Float, text:String)
	{
		var label:FlxText = new FlxText(x, y, 400, text, 16);
		label.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, LEFT);
		add(label);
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
