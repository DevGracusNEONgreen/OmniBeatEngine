import haxe.Json;
import sys.io.File;
import sys.FileSystem;

/**
 * Export an OpenAI-style chat JSONL file from the knowledge pack,
 * the script templates, and thumbs-up chat logs.
 *
 * From the repo root:
 *   haxe -cp tools/build_dataset --run BuildDataset
 *
 * xAI's public docs describe chat completions and batch inference.
 * They do not document a fine-tuning upload. Confirm the target
 * provider's current docs before using this file to train anything.
 */
class BuildDataset
{
	static function main()
	{
		var lines:Array<String> = [];
		var system:String = 'You are Grok Bot, an OmniBeat Engine modding assistant. Answer with the engine file formats.';
		var packPath:String = 'assets/shared/data/knowledge/pack.json';
		if (!FileSystem.exists(packPath))
		{
			Sys.println('Missing ' + packPath);
			Sys.exit(1);
		}
		var pack:Dynamic = Json.parse(File.getContent(packPath));
		var chunks:Array<Dynamic> = cast pack.chunks;
		for (chunk in chunks)
		{
			if (chunk == null || chunk.title == null || chunk.text == null)
				continue;
			lines.push(chat(system, 'Explain ' + chunk.title + ' for OmniBeat Engine.', chunk.text));
		}

		addFile(lines, system, 'Show a Lua script skeleton for a song script.', 'docs/scripts/TemplateScript.lua');
		addFile(lines, system, 'Show an HScript skeleton for a song script.', 'docs/scripts/TemplateScript.hx');

		var sessions:String = 'training/sessions';
		var kept:Int = 0;
		var skipped:Int = 0;
		if (FileSystem.exists(sessions) && FileSystem.isDirectory(sessions))
		{
			for (name in FileSystem.readDirectory(sessions))
			{
				if (!StringTools.endsWith(name, '.json'))
					continue;
				try
				{
					var row:Dynamic = Json.parse(File.getContent(sessions + '/' + name));
					if (row.rating != 'up' || row.messages == null)
					{
						skipped++;
						continue;
					}
					lines.push(Json.stringify({messages: row.messages}));
					kept++;
				}
				catch (e:Dynamic)
				{
					skipped++;
				}
			}
		}

		if (!FileSystem.exists('training'))
			FileSystem.createDirectory('training');
		var out:String = 'training/fnf-omnibeat.jsonl';
		File.saveContent(out, lines.join('\n') + '\n');
		Sys.println('Wrote ' + lines.length + ' examples to ' + out + ' (' + kept + ' thumbs-up sessions, ' + skipped + ' skipped).');
	}

	static function addFile(lines:Array<String>, system:String, question:String, path:String)
	{
		if (!FileSystem.exists(path))
			return;
		var body:String = File.getContent(path);
		if (body.length > 4000)
			body = body.substr(0, 4000);
		lines.push(chat(system, question, body));
	}

	static function chat(system:String, user:String, assistant:String):String
	{
		return Json.stringify({
			messages: [
				{role: 'system', content: system},
				{role: 'user', content: user},
				{role: 'assistant', content: assistant}
			]
		});
	}
}
