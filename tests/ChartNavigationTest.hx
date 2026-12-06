/**
 * Run from the repository root:
 *   haxe -cp source -cp tests --run ChartNavigationTest
 */
class ChartNavigationTest
{
	static var failed:Int = 0;

	static function eq(name:String, got:Int, expect:Int)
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
		eq('null', backend.ChartNavigation.sectionIndexAtTime(null, 0), 0);
		eq('empty', backend.ChartNavigation.sectionIndexAtTime([], 10), 0);

		var times:Array<Float> = [0, 4000, 8000];
		eq('start', backend.ChartNavigation.sectionIndexAtTime(times, 0), 0);
		eq('just before boundary', backend.ChartNavigation.sectionIndexAtTime(times, 3999.9), 0);
		eq('boundary', backend.ChartNavigation.sectionIndexAtTime(times, 4000), 1);
		eq('middle of section', backend.ChartNavigation.sectionIndexAtTime(times, 6500), 1);
		eq('last section', backend.ChartNavigation.sectionIndexAtTime(times, 8000), 2);
		eq('past the end', backend.ChartNavigation.sectionIndexAtTime(times, 99999), 2);
		eq('before the first section', backend.ChartNavigation.sectionIndexAtTime([100, 200], 50), 0);
		eq('duplicate start keeps the last index', backend.ChartNavigation.sectionIndexAtTime([0, 0, 4000], 0), 1);
		eq('nan start is skipped', backend.ChartNavigation.sectionIndexAtTime([Math.NaN, 0, 1000], 0), 1);

		if (failed > 0)
		{
			Sys.println('$failed failed');
			Sys.exit(1);
		}
		Sys.println('all passed');
	}
}
