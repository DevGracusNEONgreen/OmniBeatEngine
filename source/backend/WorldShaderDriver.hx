package backend;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.addons.display.FlxRuntimeShader;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;

/**
 * Applies the saved world shader and the day/night neon pass.
 * Neon is drawn after the world shader, so effects such as rain stay visible under the glow.
 * None plus daytime removes only filters this driver installed.
 */
class WorldShaderDriver
{
	static var worldShader:FlxRuntimeShader;
	static var worldFilter:ShaderFilter;
	static var worldBuilt:Int = -1;
	static var neonShader:FlxRuntimeShader;
	static var neonFilter:ShaderFilter;
	static var time:Float = 0;
	static var dynamicSeconds:Float = 0;
	static var owned:Map<FlxCamera, Bool> = new Map();

	public static function sync(camera:FlxCamera, elapsed:Float):Void
	{
		if (camera == null)
			return;
		time += elapsed;
		var worldIndex:Int = WorldShaderList.clampIndex(ClientPrefs.data.worldShader);
		if (worldIndex != ClientPrefs.data.worldShader)
			ClientPrefs.data.worldShader = worldIndex;
		var mode:Int = TimeOfDay.clampIndex(ClientPrefs.data.timeOfDay);
		if (mode != ClientPrefs.data.timeOfDay)
			ClientPrefs.data.timeOfDay = mode;
		if (mode == 1)
			dynamicSeconds += elapsed;

		var hour:Float = mode == 1 ? TimeOfDay.dynamicHour(dynamicSeconds) : clockHour();
		var look:Array<Float> = TimeOfDay.look(mode, hour);
		var useWorld:Bool = worldIndex > 0 && ensureWorld(worldIndex);
		var useNeon:Bool = (look[0] > 0.02 || look[1] > 0.02) && ensureNeon();

		if (!useWorld && !useNeon)
		{
			if (owned.exists(camera))
			{
				camera.filters = null;
				owned.remove(camera);
			}
			return;
		}

		if (useWorld)
		{
			worldShader.setFloat('iTime', time);
			worldShader.setFloat('uIntensity', 1.0);
		}
		if (useNeon)
		{
			var rgb:Array<Float> = TimeOfDay.neonRgb(ClientPrefs.data.vipTheme);
			neonShader.setFloat('iTime', time);
			neonShader.setFloat('uNightAmount', look[0]);
			neonShader.setFloat('uSunsetAmount', look[1]);
			neonShader.setFloat('uBeatPulse', beatPulse());
			neonShader.setFloat('uNeonR', rgb[0]);
			neonShader.setFloat('uNeonG', rgb[1]);
			neonShader.setFloat('uNeonB', rgb[2]);
		}

		var filters:Array<BitmapFilter> = [];
		if (useWorld)
			filters.push(worldFilter);
		if (useNeon)
			filters.push(neonFilter);
		camera.filters = filters;
		owned.set(camera, true);
	}

	static function clockHour():Float
	{
		var now:Date = Date.now();
		return TimeOfDay.clockHour(now.getHours(), now.getMinutes(), now.getSeconds());
	}

	static function beatPulse():Float
	{
		if (FlxG.sound.music != null && FlxG.sound.music.playing && Conductor.crochet > 1)
		{
			var phase:Float = (Conductor.songPosition % Conductor.crochet) / Conductor.crochet;
			if (phase < 0)
				phase += 1;
			var falloff:Float = 1 - phase;
			return falloff * falloff;
		}
		return 0.55 + 0.45 * Math.sin(time * 1.6);
	}

	static function ensureWorld(index:Int):Bool
	{
		if (worldShader != null && worldFilter != null && worldBuilt == index)
			return true;
		var source:String = WorldShaderList.fragment(index);
		if (source == null)
			return false;
		try
		{
			worldShader = new FlxRuntimeShader(source);
			worldFilter = new ShaderFilter(worldShader);
			worldBuilt = index;
			return true;
		}
		catch (e:Dynamic)
		{
			trace('World shader ' + WorldShaderList.names[index] + ' failed: ' + e);
			worldShader = null;
			worldFilter = null;
			worldBuilt = -1;
			return false;
		}
	}

	static function ensureNeon():Bool
	{
		if (neonShader != null && neonFilter != null)
			return true;
		try
		{
			neonShader = new FlxRuntimeShader(TimeOfDay.fragment());
			neonFilter = new ShaderFilter(neonShader);
			return true;
		}
		catch (e:Dynamic)
		{
			trace('Neon shader failed: ' + e);
			neonShader = null;
			neonFilter = null;
			return false;
		}
	}
}
