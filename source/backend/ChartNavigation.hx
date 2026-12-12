package backend;

/**
 * Chart-editor navigation that does not depend on Flixel, so it can be unit tested
 * with `haxe -cp source -cp tests --run ChartNavigationTest`.
 *
 * Section start times are milliseconds and must be sorted ascending.
 */
class ChartNavigation
{
	/**
	 * Section that contains `timeMs`.
	 * Returns 0 when `sectionTimes` is null, empty, or the time is before every section.
	 * If several sections share a start time, the last of them wins, which is what the
	 * chart editor's old forward scan did.
	 */
	public static function sectionIndexAtTime(sectionTimes:Array<Float>, timeMs:Float):Int
	{
		if (sectionTimes == null || sectionTimes.length == 0)
			return 0;

		var index:Int = 0;
		for (i in 0...sectionTimes.length)
		{
			var start:Float = sectionTimes[i];
			if (Math.isNaN(start))
				continue;
			if (start <= timeMs)
				index = i;
			else
				break;
		}
		return index;
	}
}
