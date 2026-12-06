package backend;

import haxe.crypto.Md5;

/**
 * Replay decisions that do not need Flixel, so `haxe --run` can test them.
 * Event times are song-position milliseconds and must be in ascending order.
 */
class ReplayTiming
{
	/** MD5 of the chart file that was actually loaded. Empty when there is no chart text. */
	public static function hashChart(raw:String):String
	{
		if (raw == null || raw.length == 0)
			return '';
		return Md5.encode(raw);
	}

	/**
	 * First index at or after `from` whose time is still in the future.
	 * Events with `t <= songPos` are due and are not included in the result.
	 */
	public static function indexAfter(times:Array<Float>, from:Int, songPos:Float):Int
	{
		var i:Int = from;
		if (times == null)
			return i < 0 ? 0 : i;
		if (i < 0)
			i = 0;
		while (i < times.length && times[i] <= songPos)
			i++;
		return i;
	}

	/** First event that should still be played after a seek to `songPos`. Events strictly earlier are already in the past. */
	public static function indexAtSeek(times:Array<Float>, songPos:Float):Int
	{
		if (times == null)
			return 0;
		var i:Int = 0;
		while (i < times.length && times[i] < songPos)
			i++;
		return i;
	}
}
