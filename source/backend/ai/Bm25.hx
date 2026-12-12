package backend.ai;

/**
 * Small BM25 ranker. Tokens are lowercase letters and digits.
 * Scores at or below zero are dropped.
 */
class Bm25
{
	public static inline var K1:Float = 1.2;
	public static inline var B:Float = 0.75;

	public static function tokenize(text:String):Array<String>
	{
		var out:Array<String> = [];
		if (text == null)
			return out;
		var current:String = '';
		var lower:String = text.toLowerCase();
		for (i in 0...lower.length)
		{
			var code:Int = foldPolish(lower.charCodeAt(i));
			if (code >= 'A'.code && code <= 'Z'.code)
				code += 32;
			var ok:Bool = (code >= 'a'.code && code <= 'z'.code) || (code >= '0'.code && code <= '9'.code);
			if (ok)
				current += String.fromCharCode(code);
			else if (current.length > 0)
			{
				out.push(current);
				current = '';
			}
		}
		if (current.length > 0)
			out.push(current);
		return out;
	}

	/** Returns document indexes, best first, at most `k`. */
	public static function top(docs:Array<String>, query:String, k:Int):Array<Int>
	{
		var ranked:Array<Int> = [];
		if (docs == null || docs.length == 0 || k < 1)
			return ranked;
		var q:Array<String> = unique(tokenize(query));
		if (q.length == 0)
			return ranked;

		var tokenized:Array<Array<String>> = [];
		var avg:Float = 0;
		for (doc in docs)
		{
			var tokens:Array<String> = tokenize(doc);
			tokenized.push(tokens);
			avg += tokens.length;
		}
		avg = avg / docs.length;
		if (avg <= 0)
			avg = 1;

		var df:Map<String, Int> = new Map();
		for (term in q)
		{
			var count:Int = 0;
			for (tokens in tokenized)
				if (countOf(tokens, term) > 0)
					count++;
			df.set(term, count);
		}

		var scores:Array<{i:Int, s:Float}> = [];
		for (i in 0...docs.length)
		{
			var tokens:Array<String> = tokenized[i];
			var score:Float = 0;
			var len:Float = tokens.length;
			for (term in q)
			{
				var tf:Int = countOf(tokens, term);
				if (tf == 0)
					continue;
				var n:Int = df.get(term);
				var idf:Float = Math.log(1 + (docs.length - n + 0.5) / (n + 0.5));
				var denom:Float = tf + K1 * (1 - B + B * len / avg);
				score += idf * (tf * (K1 + 1)) / denom;
			}
			if (score > 0)
				scores.push({i: i, s: score});
		}
		scores.sort(function(a, b) return a.s > b.s ? -1 : (a.s < b.s ? 1 : 0));
		var limit:Int = scores.length < k ? scores.length : k;
		for (n in 0...limit)
			ranked.push(scores[n].i);
		return ranked;
	}

	/** Maps Polish letters onto ASCII so queries match with or without diacritics. */
	static function foldPolish(code:Int):Int
	{
		return switch (code)
		{
			case 0x0105, 0x0104: 'a'.code; // ą Ą
			case 0x0107, 0x0106: 'c'.code; // ć Ć
			case 0x0119, 0x0118: 'e'.code; // ę Ę
			case 0x0142, 0x0141: 'l'.code; // ł Ł
			case 0x0144, 0x0143: 'n'.code; // ń Ń
			case 0x00F3, 0x00D3: 'o'.code; // ó Ó
			case 0x015B, 0x015A: 's'.code; // ś Ś
			case 0x017A, 0x0179: 'z'.code; // ź Ź
			case 0x017C, 0x017B: 'z'.code; // ż Ż
			default: code;
		}
	}

	static function unique(tokens:Array<String>):Array<String>
	{
		var out:Array<String> = [];
		var seen:Map<String, Bool> = new Map();
		for (token in tokens)
		{
			if (!seen.exists(token))
			{
				seen.set(token, true);
				out.push(token);
			}
		}
		return out;
	}

	static function countOf(tokens:Array<String>, term:String):Int
	{
		var n:Int = 0;
		for (token in tokens)
			if (token == term)
				n++;
		return n;
	}
}
