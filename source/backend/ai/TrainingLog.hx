package backend.ai;

import haxe.Json;

class TrainingLog
{
	public static function enabled():Bool
	{
		return ClientPrefs.data.aiSaveSessions;
	}

	public static function save(bot:String, model:String, userText:String, assistantText:String, rating:String):String
	{
		#if !sys
		return 'Training logs are written by the desktop build.';
		#else
		if (!enabled())
			return 'Turn on Save training chats in Options → AI Chat first.';
		try
		{
			if (!FileSystem.exists('training'))
				FileSystem.createDirectory('training');
			if (!FileSystem.exists('training/sessions'))
				FileSystem.createDirectory('training/sessions');
			var row:Dynamic = {
				rating: rating,
				bot: bot,
				model: model,
				messages: [
					{role: 'user', content: userText},
					{role: 'assistant', content: assistantText}
				]
			};
			var path:String = 'training/sessions/' + Date.now().getTime() + '-' + rating + '.json';
			File.saveContent(path, Json.stringify(row));
			return 'Saved a $rating example to $path';
		}
		catch (e:Dynamic)
		{
			return 'Could not save the training example.';
		}
		#end
	}
}
