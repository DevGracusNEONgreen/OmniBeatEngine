package states;

import backend.ai.AiActions;
import substates.AiChatSubState;

class AiChatState extends MusicBeatState
{
	override function create()
	{
		super.create();
		var bg:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		bg.scale.set(FlxG.width, FlxG.height);
		bg.updateHitbox();
		add(bg);
		openSubState(new AiChatSubState(AiActions.contextFromPlay()));
	}

	override function closeSubState()
	{
		super.closeSubState();
		MusicBeatState.switchState(new MainMenuState());
	}
}
