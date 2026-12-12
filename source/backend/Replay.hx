package backend;

import haxe.Json;
import openfl.utils.Assets;

/**
 * One recorded press or release. `t` is the song position in milliseconds,
 * `k` is the lane (0 left, 1 down, 2 up, 3 right), `d` is true for a press.
 */
typedef ReplayInput = {
	var t:Float;
	var k:Int;
	var d:Bool;
}

typedef ReplayData = {
	var version:Int;
	var song:String;
	var songName:String;
	var difficulty:String;
	var chart:String;
	var chartHash:String;
	var score:Int;
	var accuracy:Float;
	var rating:String;
	var date:String;
	var inputs:Array<ReplayInput>;
}

/**
 * Records player note inputs and plays them back.
 * Files are JSON in a `replays/` folder next to the working directory.
 * Desktop builds can write that folder. HTML5 cannot.
 */
class Replay
{
	public static inline var VERSION:Int = 1;
	public static inline var DIRECTORY:String = 'replays';

	public static var watching:Bool = false;
	public static var openedFromFreeplay:Bool = false;
	public static var active:ReplayData = null;

	public static var recordEnabled:Bool = false;
	static var recording:Array<ReplayInput> = [];
	static var recordedSong:String = '';
	static var recordedSongName:String = '';
	static var recordedDifficulty:String = '';
	static var recordedChart:String = '';
	static var recordedHash:String = '';

	public static var cursor:Int = 0;
	public static var held:Array<Bool> = [false, false, false, false];
	static var times:Array<Float> = [];

	public static function beginRecording(songId:String, songName:String, difficulty:String, chartId:String, allow:Bool)
	{
		recording = [];
		recordedSong = songId;
		recordedSongName = songName;
		recordedDifficulty = difficulty;
		recordedChart = chartId;
		recordedHash = Song.loadedChartHash;
		recordEnabled = allow && !watching && recordedHash != null && recordedHash.length > 0;
		#if !sys
		recordEnabled = false;
		#end
	}

	public static function record(songPos:Float, lane:Int, down:Bool)
	{
		if (!recordEnabled || watching || lane < 0 || lane > 3)
			return;
		recording.push({t: songPos, k: lane, d: down});
	}

	public static function finishRecording(score:Int, accuracyPercent:Float, rating:String):String
	{
		if (!recordEnabled || watching)
			return null;
		recordEnabled = false;

		var accuracy:Float = Math.isNaN(accuracyPercent) ? 0 : accuracyPercent;
		var data:ReplayData = {
			version: VERSION,
			song: recordedSong,
			songName: recordedSongName,
			difficulty: recordedDifficulty,
			chart: recordedChart,
			chartHash: recordedHash,
			score: score,
			accuracy: accuracy,
			rating: rating == null || rating.length == 0 ? '?' : rating,
			date: timestamp(Date.now()),
			inputs: recording
		};
		recording = [];

		#if sys
		try
		{
			if (!FileSystem.exists(DIRECTORY))
				FileSystem.createDirectory(DIRECTORY);
			var file = '$DIRECTORY/${safe(recordedChart)}-${Date.now().getTime()}.json';
			File.saveContent(file, Json.stringify(data, null, '  '));
			trace('Saved replay $file');
			return file;
		}
		catch (e:Dynamic)
		{
			trace('Could not save replay: $e');
		}
		#end
		return null;
	}

	public static function list():Array<ReplayData>
	{
		var out:Array<ReplayData> = [];
		#if sys
		if (!FileSystem.exists(DIRECTORY) || !FileSystem.isDirectory(DIRECTORY))
			return out;
		var files = FileSystem.readDirectory(DIRECTORY);
		files.sort(function(a:String, b:String) return a < b ? 1 : (a > b ? -1 : 0));
		for (name in files)
		{
			if (name == null || !StringTools.endsWith(name.toLowerCase(), '.json'))
				continue;
			try
			{
				var data:ReplayData = cast Json.parse(File.getContent('$DIRECTORY/$name'));
				if (data == null || data.version != VERSION || data.chartHash == null || data.song == null || data.chart == null)
					continue;
				if (data.inputs == null)
					data.inputs = [];
				out.push(data);
			}
			catch (e:Dynamic)
			{
				trace('Skipped unreadable replay $name: $e');
			}
		}
		#end
		return out;
	}

	/** Chart hash for a saved replay, or '' when the chart file is gone. */
	public static function hashSavedChart(song:String, chart:String):String
	{
		if (song == null || chart == null)
			return '';
		var path:String = Paths.json('$song/$chart');
		var raw:String = null;
		#if sys
		if (FileSystem.exists(path))
			raw = File.getContent(path);
		else
		#end
		if (Assets.exists(path))
			raw = Assets.getText(path);
		return ReplayTiming.hashChart(raw);
	}

	public static function chartStillMatches(data:ReplayData):Bool
	{
		if (data == null || data.chartHash == null || data.chartHash.length == 0)
			return false;
		return hashSavedChart(data.song, data.chart) == data.chartHash;
	}

	public static function watch(data:ReplayData, fromFreeplay:Bool):Bool
	{
		if (!chartStillMatches(data))
			return false;

		openedFromFreeplay = fromFreeplay;
		watching = true;
		active = data;
		preparePlayback();
		PlayState.isStoryMode = false;
		PlayState.chartingMode = false;

		var names:Array<String> = ['Easy', 'Normal', 'Hard'];
		var idx:Int = names.indexOf(data.difficulty);
		if (idx < 0)
			idx = 1;
		Difficulty.list = names.copy();
		PlayState.storyDifficulty = idx;

		Song.loadFromJson(data.chart, data.song);
		if (Song.loadedChartHash != data.chartHash)
		{
			stopWatching();
			return false;
		}

		LoadingState.prepareToSong();
		LoadingState.loadAndSwitchState(new states.PlayState());
		return true;
	}

	public static function preparePlayback()
	{
		cursor = 0;
		held = [false, false, false, false];
		times = [];
		if (active != null && active.inputs != null)
			for (ev in active.inputs)
				times.push(ev.t);
	}

	public static function playDue(songPos:Float, onPress:Int->Void, onRelease:Int->Void)
	{
		if (!watching || active == null || active.inputs == null)
			return;
		var end:Int = ReplayTiming.indexAfter(times, cursor, songPos);
		while (cursor < end)
		{
			var ev:ReplayInput = active.inputs[cursor];
			cursor++;
			var lane:Int = ev.k;
			if (lane < 0 || lane > 3)
				continue;
			held[lane] = ev.d;
			if (ev.d)
				onPress(lane);
			else
				onRelease(lane);
		}
	}

	public static function seek(songPos:Float)
	{
		if (!watching || active == null || active.inputs == null)
			return;
		cursor = ReplayTiming.indexAtSeek(times, songPos);
		held = [false, false, false, false];
		for (i in 0...cursor)
		{
			var ev:ReplayInput = active.inputs[i];
			if (ev.k >= 0 && ev.k < 4)
				held[ev.k] = ev.d;
		}
	}

	public static function stopWatching()
	{
		watching = false;
		active = null;
		recordEnabled = false;
		cursor = 0;
		held = [false, false, false, false];
		times = [];
	}

	/** Menu to open after a replay finishes or the player quits it. Clears watch mode. */
	public static function menuState():MusicBeatState
	{
		var fromFreeplay:Bool = openedFromFreeplay;
		stopWatching();
		return new states.ReplaySelectState(fromFreeplay);
	}

	public static function watermark(rate:Float):String
	{
		var shown:String = Std.string(rate);
		if (rate == 0.5)
			shown = '0.5';
		else if (rate == 1)
			shown = '1';
		else if (rate == 2)
			shown = '2';
		return 'REPLAY  ${shown}x    [1] 0.5x   [2] 1x   [3] 2x   ENTER pause';
	}

	static function timestamp(date:Date):String
	{
		return pad(date.getFullYear(), 4) + '-' + pad(date.getMonth() + 1, 2) + '-' + pad(date.getDate(), 2)
			+ ' ' + pad(date.getHours(), 2) + ':' + pad(date.getMinutes(), 2);
	}

	static function pad(n:Int, len:Int):String
	{
		var s:String = Std.string(n);
		while (s.length < len)
			s = '0' + s;
		return s;
	}

	static function safe(name:String):String
	{
		if (name == null || name.length == 0)
			return 'song';
		var out:String = '';
		for (i in 0...name.length)
		{
			var c:String = name.charAt(i);
			var ok:Bool = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9') || c == '-' || c == '_';
			out += ok ? c : '-';
		}
		return out;
	}
}
