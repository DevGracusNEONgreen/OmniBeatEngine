package options;

import backend.Mods;
import objects.Note;
import objects.StrumNote;

class VipOptionsSubState extends MusicBeatSubstate
{
	static final themes:Array<{name:String, color:FlxColor}> = [
		{name: 'Violet', color: 0xFF6B4CFF},
		{name: 'Teal', color: 0xFF1AA6A6},
		{name: 'Amber', color: 0xFFE6A817}
	];

	var skins:Array<String> = [];
	var skinIndex:Int = 0;
	var themeIndex:Int = 0;
	var title:FlxText;
	var skinLabel:FlxText;
	var themeLabel:FlxText;
	var glow:FlxSprite;
	var bg:FlxSprite;
	var notes:FlxTypedGroup<StrumNote>;
	var bob:Float = 0;

	override function create()
	{
		skins = Mods.mergeAllTextsNamed('images/noteSkins/list.txt');
		if (skins == null)
			skins = [];
		skins.insert(0, 'Default');
		skinIndex = skins.indexOf(ClientPrefs.data.noteSkin);
		if (skinIndex < 0)
			skinIndex = 0;
		themeIndex = ClientPrefs.data.vipTheme;
		if (themeIndex < 0 || themeIndex >= themes.length)
			themeIndex = 0;

		bg = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, themes[themeIndex].color);
		bg.alpha = 0;
		add(bg);
		FlxTween.tween(bg, {alpha: 1}, 0.35, {ease: FlxEase.quadOut});

		glow = new FlxSprite(80, 150).makeGraphic(FlxG.width - 160, 70, 0xFFFFFFFF);
		glow.alpha = 0.25;
		add(glow);

		title = new FlxText(0, -40, FlxG.width, 'VIP OPTIONS', 36);
		title.setFormat(Paths.font('vcr.ttf'), 36, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(title);
		FlxTween.tween(title, {y: 36}, 0.45, {ease: FlxEase.backOut});

		skinLabel = new FlxText(0, 168, FlxG.width, '', 22);
		skinLabel.setFormat(Paths.font('vcr.ttf'), 22, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(skinLabel);
		themeLabel = new FlxText(0, 250, FlxG.width, '', 22);
		themeLabel.setFormat(Paths.font('vcr.ttf'), 22, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(themeLabel);

		var hint:FlxText = new FlxText(40, FlxG.height - 48, FlxG.width - 80, 'LEFT/RIGHT skin    UP/DOWN theme    ESC back', 16);
		hint.setFormat(Paths.font('vcr.ttf'), 16, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		add(hint);

		notes = new FlxTypedGroup<StrumNote>();
		add(notes);
		for (i in 0...Note.colArray.length)
		{
			var note:StrumNote = new StrumNote(0, FlxG.height - 180, i, 0);
			notes.add(note);
		}
		layoutNotes();
		refreshLabels();
		applySkin();
		super.create();
	}

	function layoutNotes()
	{
		var i:Int = 0;
		notes.forEach(function(note:StrumNote)
		{
			note.x = 360 + i * 140;
			note.y = FlxG.height - 180;
			i++;
		});
	}

	function refreshLabels()
	{
		skinLabel.text = 'Note skin: ' + skins[skinIndex];
		themeLabel.text = 'Menu theme: ' + themes[themeIndex].name;
		bg.color = themes[themeIndex].color;
	}

	function applySkin()
	{
		ClientPrefs.data.noteSkin = skins[skinIndex];
		ClientPrefs.data.vipTheme = themeIndex;
		ClientPrefs.saveSettings();
		notes.forEach(function(note:StrumNote)
		{
			var skin:String = Note.defaultNoteSkin;
			var custom:String = skin + Note.getNoteSkinPostfix();
			if (Paths.fileExists('images/$custom.png', IMAGE))
				skin = custom;
			note.texture = skin;
			note.reloadNote();
			note.playAnim('static');
			note.centerOffsets();
			note.centerOrigin();
		});
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		bob += elapsed;
		glow.alpha = 0.18 + Math.sin(bob * 3) * 0.08;
		notes.forEach(function(note:StrumNote)
		{
			note.y = (FlxG.height - 180) + Math.sin(bob * 2 + note.ID) * 6;
		});

		if (controls.UI_LEFT_P)
			changeSkin(-1);
		else if (controls.UI_RIGHT_P)
			changeSkin(1);
		else if (controls.UI_UP_P)
			changeTheme(-1);
		else if (controls.UI_DOWN_P)
			changeTheme(1);
		else if (FlxG.keys.justPressed.ESCAPE || controls.BACK)
			close();
	}

	function changeSkin(delta:Int)
	{
		if (skins.length == 0)
			return;
		skinIndex += delta;
		if (skinIndex < 0)
			skinIndex = skins.length - 1;
		if (skinIndex >= skins.length)
			skinIndex = 0;
		FlxTween.tween(skinLabel, {alpha: 1}, 0.15);
		skinLabel.alpha = 0.3;
		refreshLabels();
		applySkin();
	}

	function changeTheme(delta:Int)
	{
		themeIndex += delta;
		if (themeIndex < 0)
			themeIndex = themes.length - 1;
		if (themeIndex >= themes.length)
			themeIndex = 0;
		themeLabel.alpha = 0.3;
		FlxTween.tween(themeLabel, {alpha: 1}, 0.15);
		refreshLabels();
		ClientPrefs.data.vipTheme = themeIndex;
		ClientPrefs.saveSettings();
	}
}
