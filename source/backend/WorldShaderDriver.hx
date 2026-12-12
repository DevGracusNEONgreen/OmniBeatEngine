package backend;

import flixel.FlxCamera;
import flixel.addons.display.FlxRuntimeShader;
import openfl.filters.ShaderFilter;

/**
 * Applies the saved world shader to a camera and advances iTime.
 * None removes only a filter this driver installed.
 */
class WorldShaderDriver
{
	static var shader:FlxRuntimeShader;
	static var filter:ShaderFilter;
	static var builtFor:Int = -1;
	static var time:Float = 0;
	static var owned:Map<FlxCamera, Bool> = new Map();

	public static function sync(camera:FlxCamera, elapsed:Float):Void
	{
		if (camera == null)
			return;
		var index:Int = WorldShaderList.clampIndex(ClientPrefs.data.worldShader);
		if (index != ClientPrefs.data.worldShader)
			ClientPrefs.data.worldShader = index;
		time += elapsed;
		if (index <= 0)
		{
			if (owned.exists(camera))
			{
				camera.filters = null;
				owned.remove(camera);
			}
			return;
		}
		if (!ensure(index))
			return;
		shader.setFloat('iTime', time);
		shader.setFloat('uIntensity', 1.0);
		camera.filters = [filter];
		owned.set(camera, true);
	}

	static function ensure(index:Int):Bool
	{
		if (shader != null && filter != null && builtFor == index)
			return true;
		var source:String = WorldShaderList.fragment(index);
		if (source == null)
			return false;
		try
		{
			shader = new FlxRuntimeShader(source);
			filter = new ShaderFilter(shader);
			builtFor = index;
			return true;
		}
		catch (e:Dynamic)
		{
			trace('World shader ' + WorldShaderList.names[index] + ' failed: ' + e);
			shader = null;
			filter = null;
			builtFor = -1;
			return false;
		}
	}
}
