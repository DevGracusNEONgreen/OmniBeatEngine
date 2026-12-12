class ReplayTimingTest
{
	static var failed:Int = 0;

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
		eq('empty chart', backend.ReplayTiming.hashChart(null), '');
		eq('blank chart', backend.ReplayTiming.hashChart(''), '');
		var hash = backend.ReplayTiming.hashChart('{"song":"Bopeebo"}');
		eq('stable hash', backend.ReplayTiming.hashChart('{"song":"Bopeebo"}'), hash);
		eq('hash changes with the chart', backend.ReplayTiming.hashChart('{"song":"Bopeebo"}') != backend.ReplayTiming.hashChart('{"song":"Fresh"}'), true);
		eq('hash length', hash.length, 32);

		var times:Array<Float> = [0, 10, 10, 25];
		eq('none due yet', backend.ReplayTiming.indexAfter(times, 0, -1), 0);
		eq('first event due', backend.ReplayTiming.indexAfter(times, 0, 0), 1);
		eq('tied events are both due', backend.ReplayTiming.indexAfter(times, 0, 10), 3);
		eq('cursor does not rewind', backend.ReplayTiming.indexAfter(times, 3, 10), 3);
		eq('rest of the song', backend.ReplayTiming.indexAfter(times, 0, 100), 4);
		eq('null times', backend.ReplayTiming.indexAfter(null, 2, 10), 2);

		eq('seek before the first event', backend.ReplayTiming.indexAtSeek(times, -5), 0);
		eq('seek keeps an event on this exact time', backend.ReplayTiming.indexAtSeek(times, 10), 1);
		eq('seek past a tie', backend.ReplayTiming.indexAtSeek(times, 10.01), 3);
		eq('seek past the end', backend.ReplayTiming.indexAtSeek(times, 25), 3);
		eq('seek after the last event', backend.ReplayTiming.indexAtSeek(times, 26), 4);

		if (failed > 0)
		{
			Sys.println('$failed failed');
			Sys.exit(1);
		}
		Sys.println('all passed');
	}
}
