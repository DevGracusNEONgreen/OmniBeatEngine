class AiToolsTest
{
	static var failed:Int = 0;

	static function near(name:String, got:Float, expect:Float)
	{
		if (Math.abs(got - expect) > 0.08)
		{
			Sys.println('FAIL $name: got $got expected $expect');
			failed++;
		}
		else
			Sys.println('ok   $name');
	}

	static function eq(name:String, got:Dynamic, expect:Dynamic)
	{
		if (got != expect)
		{
			Sys.println('FAIL $name: got $got expected $expect');
			failed++;
		}
		else
			Sys.println('ok   $name');
	}

	static function main()
	{
		var raw = '{"tools":[{"id":"aseprite","name":"Aseprite","category":"graphics","args":["{file}"],"windows":["%LOCALAPPDATA%/Aseprite.exe"],"linux":["aseprite"],"mac":[]}]}';
		var tools = backend.ai.ToolIndex.parse(raw);
		eq('parsed one tool', tools.length, 1);
		eq('tool id', tools[0].id, 'aseprite');

		var extra = backend.ai.ToolIndex.parse('{"tools":[{"id":"aseprite","name":"Aseprite Nightly","category":"graphics","args":["--batch","{file}"],"windows":[],"linux":["/opt/aseprite"],"mac":[]},{"id":"krita","name":"Krita","category":"graphics","args":["{file}"],"windows":[],"linux":["krita"],"mac":[]}]}');
		var merged = backend.ai.ToolIndex.merge(tools, extra);
		eq('merge keeps two', merged.length, 2);
		eq('merge replaces id', backend.ai.ToolIndex.find(merged, 'aseprite').name, 'Aseprite Nightly');

		var found = backend.ai.ToolIndex.search(merged, 'kri', 'graphics', 10);
		eq('search hit', found.length, 1);
		eq('search name', found[0].id, 'krita');
		eq('search limit', backend.ai.ToolIndex.search(merged, '', '', 1).length, 1);
		eq('search category miss', backend.ai.ToolIndex.search(merged, '', 'audio', 10).length, 0);

		var expanded = backend.ai.ToolIndex.expandEnv('%LOCALAPPDATA%/Aseprite.exe', function(name) return name == 'LOCALAPPDATA' ? 'C:/Users/me/AppData/Local' : null);
		eq('env expand', expanded, 'C:/Users/me/AppData/Local/Aseprite.exe');

		var picked = backend.ai.ToolIndex.firstExisting(['missing', 'found.exe'], function(path) return path == 'found.exe');
		eq('first existing', picked, 'found.exe');

		var args = backend.ai.ToolIndex.substitute(['--batch', '{file}'], 'sprites/bf.png');
		eq('arg 0', args[0], '--batch');
		eq('arg file', args[1], 'sprites/bf.png');
		eq('skip empty file token', backend.ai.ToolIndex.substitute(['{file}'], '').length, 0);

		eq('child path allowed', backend.ai.ToolIndex.isInside('/game', '/game/assets/bf.png'), true);
		eq('root itself allowed', backend.ai.ToolIndex.isInside('/game', '/game'), true);
		eq('escape rejected', backend.ai.ToolIndex.isInside('/game', '/etc/passwd'), false);
		eq('prefix trick rejected', backend.ai.ToolIndex.isInside('/game', '/game-other/file.png'), false);

		var notes = [{timeMs: 0.0, lengthMs: 500.0, lane: 0, player: true}];
		var midi = backend.ai.MidiWriter.build(notes, 120);
		eq('midi header', midi.getString(0, 4), 'MThd');
		eq('midi track', midi.getString(14, 4), 'MTrk');
		var sawNoteOn:Bool = false;
		for (i in 0...midi.length)
			if (midi.get(i) == 0x90)
				sawNoteOn = true;
		eq('contains note on', sawNoteOn, true);
		eq('lane pitch', backend.ai.MidiWriter.pitchForLane(2), 64);
		eq('zero ms is tick 0', backend.ai.MidiWriter.msToTick(0, 120), 0);
		eq('grok base url', backend.ai.GrokPresets.BASE_URL, 'https://api.x.ai/v1');
		eq('grok default model', backend.ai.GrokPresets.DEFAULT_MODEL, 'grok-4.7');
		eq('grok model is listed', backend.ai.GrokPresets.models.indexOf('grok-4.7') >= 0, true);
		eq('xai host', backend.ai.GrokPresets.isXai('https://api.x.ai/v1'), true);
		eq('other host', backend.ai.GrokPresets.isXai('https://api.openai.com/v1'), false);

		var bots = backend.ai.BotIndex.parse('{"bots":[{"id":"grok","name":"Grok Bot","avatar":"ai/grok-bot","color":"6B4CFF","system":"Be Grok."},{"id":"art","name":"Art Helper","system":"Art."}]}');
		eq('two bots', bots.length, 2);
		eq('default bot name', backend.ai.BotIndex.find(bots, null).name, 'Grok Bot');
		eq('next bot', backend.ai.BotIndex.step(bots, 'grok', 1).id, 'art');
		eq('bot prompt', backend.ai.BotIndex.find(bots, 'art').system, 'Art.');

		var docs:Array<String> = ['chart notes bpm section', 'discord presence score', 'character image animations'];
		var hit:Array<Int> = backend.ai.Bm25.top(docs, 'chart bpm notes', 1);
		eq('bm25 picks the chart', hit.length > 0 && hit[0] == 0, true);
		eq('bm25 empty query', backend.ai.Bm25.top(docs, '!!!', 2).length, 0);
		eq('polish arrows fold', backend.ai.Bm25.tokenize('Strzałki').join(','), 'strzalki');
		eq('polish arrows plain', backend.ai.Bm25.tokenize('strzalki').join(','), 'strzalki');
		eq('polish phrase fold', backend.ai.Bm25.tokenize('własny typ nuty').join(' '), 'wlasny typ nuty');
		var foldedDocs:Array<String> = ['chart notes strzalki sekcja', 'discord presence score'];
		var foldedHit:Array<Int> = backend.ai.Bm25.top(foldedDocs, 'strzałki', 1);
		eq('diacritic query hits plain text', foldedHit.length > 0 && foldedHit[0] == 0, true);
		var markedDocs:Array<String> = ['wykres nuty strzałki', 'discord presence'];
		var plainHit:Array<Int> = backend.ai.Bm25.top(markedDocs, 'strzalki', 1);
		eq('plain query hits diacritic text', plainHit.length > 0 && plainHit[0] == 0, true);

		var packPath:String = 'assets/shared/data/knowledge/pack.json';
		if (!sys.FileSystem.exists(packPath))
		{
			Sys.println('FAIL knowledge pack missing');
			failed++;
		}
		else
		{
			var pack:Dynamic = haxe.Json.parse(sys.io.File.getContent(packPath));
			eq('pack version', pack.version, 2);
			var chunks:Array<Dynamic> = cast pack.chunks;
			eq('pack chunk count', chunks.length, 26);
			var texts:Array<String> = [];
			var ids:Array<String> = [];
			for (chunk in chunks)
			{
				if (chunk == null || chunk.text == null)
				{
					Sys.println('FAIL pack chunk missing text');
					failed++;
					continue;
				}
				ids.push(Std.string(chunk.id));
				texts.push(Std.string(chunk.title) + ' ' + Std.string(chunk.text));
			}
			var characterHit:Array<Int> = backend.ai.Bm25.top(texts, 'postać', 1);
			eq('v2 pack polish character', characterHit.length > 0 && ids[characterHit[0]] == 'character-json', true);
			var replayHit:Array<Int> = backend.ai.Bm25.top(texts, 'powtórki', 1);
			eq('v2 pack polish replays', replayHit.length > 0 && ids[replayHit[0]] == 'replays', true);
		}

		eq('world shader count', backend.WorldShaderList.names.length, 6);
		eq('world shader none', backend.WorldShaderList.names[0], 'None');
		eq('world shader rain', backend.WorldShaderList.names[1], 'Rain on Glass');
		eq('world shader wrap', backend.WorldShaderList.wrap(-1), 5);
		eq('world shader clamp', backend.WorldShaderList.clampIndex(99), 5);
		eq('none has no source', backend.WorldShaderList.fragment(0) == null, true);
		for (i in 1...backend.WorldShaderList.names.length)
		{
			var source:String = backend.WorldShaderList.fragment(i);
			eq('shader has iTime ' + i, source.indexOf('uniform float iTime') >= 0, true);
			eq('shader has intensity ' + i, source.indexOf('uniform float uIntensity') >= 0, true);
			eq('shader uses texture2D ' + i, source.indexOf('texture2D') >= 0, true);
			eq('shader stays on webgl1 ' + i, source.indexOf('#version') < 0 && source.indexOf('out vec4') < 0, true);
		}

		eq('time of day count', backend.TimeOfDay.names.length, 5);
		eq('time of day real', backend.TimeOfDay.names[0], 'Real Time');
		eq('time of day night', backend.TimeOfDay.names[4], 'Night');
		eq('time of day wrap', backend.TimeOfDay.wrap(-1), 4);
		var noon:Array<Float> = backend.TimeOfDay.fromHour(12);
		near('noon night', noon[0], 0);
		near('noon sunset', noon[1], 0);
		var late:Array<Float> = backend.TimeOfDay.fromHour(23);
		near('23 night', late[0], 1);
		near('23 sunset', late[1], 0);
		var midSunset:Array<Float> = backend.TimeOfDay.fromHour(18.5);
		near('sunset peak', midSunset[1], 1);
		near('sunset not night yet', midSunset[0], 0);
		var nightStart:Array<Float> = backend.TimeOfDay.fromHour(20);
		near('20 night', nightStart[0], 1);
		near('20 sunset gone', nightStart[1], 0);
		near('dynamic noon', backend.TimeOfDay.dynamicHour(60), 12);
		near('dynamic wrap', backend.TimeOfDay.dynamicHour(120), 0);
		near('clock hour', backend.TimeOfDay.clockHour(18, 30), 18.5);
		var forcedDay:Array<Float> = backend.TimeOfDay.look(2, 23);
		near('forced day night', forcedDay[0], 0);
		var forcedNight:Array<Float> = backend.TimeOfDay.look(4, 12);
		near('forced night', forcedNight[0], 1);
		var forcedSunset:Array<Float> = backend.TimeOfDay.look(3, 8);
		near('forced sunset', forcedSunset[1], 1);
		var neon:String = backend.TimeOfDay.fragment();
		eq('neon night uniform', neon.indexOf('uniform float uNightAmount') >= 0, true);
		eq('neon sunset uniform', neon.indexOf('uniform float uSunsetAmount') >= 0, true);
		eq('neon beat uniform', neon.indexOf('uniform float uBeatPulse') >= 0, true);
		eq('neon webgl1', neon.indexOf('#version') < 0 && neon.indexOf('texture2D') >= 0, true);

		var goodChart = '{"format":"psych_v1","song":"Test","bpm":120,"speed":1,"notes":[{"sectionBeats":4,"mustHitSection":true,"sectionNotes":[[0,0,0],[500,4,100]]}]}';
		var chartCheck = backend.ai.JsonShape.check(goodChart);
		eq('chart ok', chartCheck.ok, true);
		eq('chart kind', chartCheck.kind, 'chart');
		var bad = backend.ai.JsonShape.check('{"notes":[{"sectionNotes":[[0]]}]}');
		eq('short note rejected', bad.ok, false);
		var character = backend.ai.JsonShape.check('{"image":"characters/BF","animations":[{"anim":"idle","name":"BF idle"}]}');
		eq('character ok', character.ok, true);
		eq('fence extract', backend.ai.JsonShape.fenced('hi\n```json\n{"a":1}\n```').length, 1);

		if (failed > 0)
		{
			Sys.println('$failed failed');
			Sys.exit(1);
		}
		Sys.println('all passed');
	}
}
