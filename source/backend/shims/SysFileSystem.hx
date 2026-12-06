package backend.shims;

import openfl.utils.Assets;

/**
 * HTML5 stand-in for `sys.FileSystem`.
 * `exists` checks the embedded asset bundle. Directory listing is empty because
 * HTML5 builds do not have a mods folder on disk.
 */
class SysFileSystem
{
	public static function exists(path:String):Bool
	{
		return Assets.exists(path);
	}

	public static function isDirectory(path:String):Bool
	{
		return false;
	}

	public static function createDirectory(path:String):Void {}

	public static function readDirectory(path:String):Array<String>
	{
		return [];
	}

	public static function deleteFile(path:String):Void {}
}
