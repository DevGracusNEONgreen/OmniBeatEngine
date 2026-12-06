package states;

import backend.Replay;

class ReplaySelectState extends MusicBeatState
{
	var fromFreeplay:Bool;
	var entries:Array<ReplayData> = [];
	var skipped:Int = 0;
	var labels:Array<FlxText> = [];
	var curSelected:Int = 0;
	var title:FlxText;
	var hint:FlxText;
	var skippedText:FlxText;

	public function new(fromFreeplay:Bool = false)
	{
		super();
		this.fromFreeplay = fromFreeplay;
	}

	override function create()
	{
		persistentUpdate = true;

		#if DISCORD_ALLOWED
		DiscordClient.changePresence("Replays", null);
		#end

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.antialiasing = ClientPrefs.data.antialiasing;
		bg.color = 0xFF6B4CFF;
		add(bg);
		bg.screenCenter();

		title = new FlxText(0, 24, FlxG.width, 'REPLAYS', 32);
		title.setFormat(Paths.font('vcr.ttf'), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		title.scrollFactor.set();
		add(title);

		var saved:Array<ReplayData> = Replay.list();
		for (data in saved)
		{
			if (Replay.chartStillMatches(data))
				entries.push(data);
			else
				skipped++;
		}

		if (entries.length == 0)
		{
			var empty:FlxText = new FlxText(40, 0, FlxG.width - 80, emptyMessage(), 20);
			empty.setFormat(Paths.font('vcr.ttf'), 20, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			empty.screenCenter(Y);
			empty.scrollFactor.set();
			add(empty);
		}
		else
		{
			for (data in entries)
			{
				var label:FlxText = new FlxText(40, 0, FlxG.width - 80, rowText(data), 18);
				label.setFormat(Paths.font('vcr.ttf'), 18, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
				label.scrollFactor.set();
				add(label);
				labels.push(label);
			}
			changeSelection(0);
		}

		skippedText = new FlxText(0, FlxG.height - 58, FlxG.width, skipped > 0 ? 'Skipped $skipped (chart changed or missing).' : '', 16);
		skippedText.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		skippedText.scrollFactor.set();
		add(skippedText);

		hint = new FlxText(0, FlxG.height - 32, FlxG.width, 'UP/DOWN select    ENTER watch    BACK return', 16);
		hint.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		hint.scrollFactor.set();
		add(hint);

		super.create();
	}

	function emptyMessage():String
	{
		#if sys
		if (skipped > 0)
			return 'No playable replays.\n$skipped were skipped because the chart changed.';
		return 'No replays yet.\nFinish a song with Save Replays turned on in Options.';
		#else
		return 'Replays are saved by the desktop build.\nThis browser build cannot write a replays folder.';
		#end
	}

	function rowText(data:ReplayData):String
	{
		var name:String = data.songName != null && data.songName.length > 0 ? data.songName : data.song;
		var diff:String = data.difficulty != null ? data.difficulty : '';
		var acc:String = Std.string(data.accuracy);
		if (acc.indexOf('.') < 0)
			acc += '.00';
		var rating:String = data.rating != null ? data.rating : '?';
		var when:String = data.date != null ? data.date : '';
		return '$name  [$diff]   ${data.score}   ${acc}%   $rating   $when';
	}

	function changeSelection(change:Int = 0)
	{
		if (labels.length == 0)
			return;
		curSelected += change;
		if (curSelected < 0)
			curSelected = labels.length - 1;
		if (curSelected >= labels.length)
			curSelected = 0;

		for (i in 0...labels.length)
		{
			var label:FlxText = labels[i];
			label.y = 280 + (i - curSelected) * 36;
			label.alpha = i == curSelected ? 1 : 0.45;
			label.color = i == curSelected ? 0xFFFFFF00 : 0xFFFFFFFF;
		}
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		if (controls.BACK)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			MusicBeatState.switchState(fromFreeplay ? new FreeplayState() : new MainMenuState());
			return;
		}

		if (labels.length == 0)
			return;

		if (controls.UI_UP_P)
		{
			changeSelection(-1);
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}
		else if (controls.UI_DOWN_P)
		{
			changeSelection(1);
			FlxG.sound.play(Paths.sound('scrollMenu'));
		}

		if (controls.ACCEPT)
		{
			var data:ReplayData = entries[curSelected];
			if (!Replay.watch(data, fromFreeplay))
			{
				FlxG.sound.play(Paths.sound('cancelMenu'));
				skippedText.text = 'That replay no longer matches the chart.';
			}
		}
	}
}
