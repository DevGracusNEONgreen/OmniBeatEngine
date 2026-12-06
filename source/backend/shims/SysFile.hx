package backend.shims;

import haxe.io.Bytes;
import openfl.utils.Assets;

/**
 * HTML5 stand-in for `sys.io.File`.
 * Callers that already branch on `FileSystem.exists` hit embedded assets when the path
 * is in the OpenFL bundle, and get an empty result when it is not.
 */
class SysFile
{
	public static function getContent(path:String):String
	{
		return Assets.exists(path) ? Assets.getText(path) : "";
	}

	public static function getBytes(path:String):Bytes
	{
		return Assets.exists(path) ? Assets.getBytes(path) : Bytes.alloc(0);
	}

	public static function saveContent(path:String, content:String):Void
	{
		trace('HTML5 cannot write "$path"');
	}

	public static function saveBytes(path:String, bytes:Bytes):Void
	{
		trace('HTML5 cannot write "$path"');
	}
}
