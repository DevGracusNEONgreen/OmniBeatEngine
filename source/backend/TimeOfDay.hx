package backend;

/**
 * VIP time-of-day modes and the WebGL1 neon fragment source.
 * Real Time and Dynamic both use fromHour(). Day, Sunset, and Night are fixed.
 */
class TimeOfDay
{
	public static final names:Array<String> = ['Real Time', 'Dynamic', 'Day', 'Sunset', 'Night'];
	/** Dynamic mode walks a full day in two minutes. */
	public static inline var DYNAMIC_SECONDS:Float = 120;

	public static function clampIndex(index:Int):Int
	{
		if (index < 0)
			return 0;
		if (index >= names.length)
			return names.length - 1;
		return index;
	}

	public static function wrap(index:Int):Int
	{
		var count:Int = names.length;
		var value:Int = index % count;
		if (value < 0)
			value += count;
		return value;
	}

	public static function clockHour(hours:Int, minutes:Int, seconds:Int = 0):Float
	{
		return hours + minutes / 60 + seconds / 3600;
	}

	/** Seconds since the dynamic cycle started, mapped onto 0..24. */
	public static function dynamicHour(seconds:Float):Float
	{
		var loop:Float = seconds % DYNAMIC_SECONDS;
		if (loop < 0)
			loop += DYNAMIC_SECONDS;
		return (loop / DYNAMIC_SECONDS) * 24;
	}

	/**
	 * Night and sunset amounts for a clock hour.
	 * Day is 7:00–17:00, sunset eases across 17:00–20:00, night is 20:00–7:00.
	 * 6:00–7:00 eases out of night so the morning change is not a hard cut.
	 * Returns [night, sunset], each 0..1.
	 */
	public static function fromHour(hour:Float):Array<Float>
	{
		var h:Float = hour;
		while (h < 0)
			h += 24;
		while (h >= 24)
			h -= 24;

		if (h >= 7 && h < 17)
			return [0.0, 0.0];

		if (h >= 17 && h < 20)
		{
			var t:Float = (h - 17) / 3;
			if (t < 0.5)
				return [0.0, smooth(t / 0.5)];
			var u:Float = (t - 0.5) / 0.5;
			var s:Float = smooth(u);
			return [s, 1 - s];
		}

		if (h >= 6 && h < 7)
		{
			var dawn:Float = h - 6;
			return [1 - smooth(dawn), Math.sin(dawn * Math.PI) * 0.55];
		}

		return [1.0, 0.0];
	}

	/** mode 0 and 1 use hour. 2 Day, 3 Sunset, 4 Night. */
	public static function look(mode:Int, hour:Float):Array<Float>
	{
		switch (clampIndex(mode))
		{
			case 2: return [0.0, 0.0];
			case 3: return [0.0, 1.0];
			case 4: return [1.0, 0.0];
			default: return fromHour(hour);
		}
	}

	/** Neon tint for the saved VIP theme: violet, teal, amber. */
	public static function neonRgb(theme:Int):Array<Float>
	{
		switch (theme)
		{
			case 1: return [0.15, 0.92, 1.0];
			case 2: return [1.0, 0.62, 0.18];
			default: return [0.72, 0.28, 1.0];
		}
	}

	public static function fragment():String
		return NEON;

	static function smooth(t:Float):Float
	{
		if (t <= 0)
			return 0;
		if (t >= 1)
			return 1;
		return t * t * (3 - 2 * t);
	}

	static final NEON:String = "
		#pragma header
		uniform float iTime;
		uniform float uNightAmount;
		uniform float uSunsetAmount;
		uniform float uBeatPulse;
		uniform float uNeonR;
		uniform float uNeonG;
		uniform float uNeonB;

		float luma(vec3 c)
		{
			return dot(c, vec3(0.299, 0.587, 0.114));
		}

		void main(void)
		{
			vec2 uv = openfl_TextureCoordv;
			vec3 base = texture2D(bitmap, uv).rgb;
			float l = luma(base);

			vec3 sL = texture2D(bitmap, clamp(uv + vec2(0.0032, 0.0), 0.001, 0.999)).rgb;
			vec3 sR = texture2D(bitmap, clamp(uv + vec2(-0.0032, 0.0), 0.001, 0.999)).rgb;
			vec3 sU = texture2D(bitmap, clamp(uv + vec2(0.0, 0.0032), 0.001, 0.999)).rgb;
			vec3 sD = texture2D(bitmap, clamp(uv + vec2(0.0, -0.0032), 0.001, 0.999)).rgb;
			float nearL = (luma(sL) + luma(sR) + luma(sU) + luma(sD)) * 0.25;
			float contrast = abs(l - nearL);

			// Flat menu paper is a high, even tone. Neon cores are near-white or locally brighter than their neighbors.
			float paper = smoothstep(0.72, 0.88, l) * (1.0 - smoothstep(0.93, 0.99, l)) * (1.0 - smoothstep(0.035, 0.12, contrast));
			float lamp = max(smoothstep(0.93, 0.99, l), smoothstep(0.45, 0.78, l) * smoothstep(0.03, 0.11, contrast));
			vec3 midnight = vec3(0.012, 0.018, 0.055);
			float nightMix = clamp(0.86 * (1.0 - smoothstep(0.55, 0.96, l)) + paper * 0.85, 0.0, 1.0);
			vec3 darkened = mix(base, midnight, nightMix);
			float vig = smoothstep(0.38, 0.98, length((uv - 0.5) * vec2(1.12, 1.02)));
			darkened *= mix(1.0, 0.55, vig);

			vec3 warm = base * vec3(1.18, 0.74, 0.46) + vec3(0.06, 0.015, 0.05);
			vec3 graded = mix(base, warm, uSunsetAmount * (1.0 - uNightAmount));
			graded = mix(graded, darkened, uNightAmount);

			vec3 core = mix(base, vec3(1.0, 0.97, 0.9), 0.85);

			vec3 inner = vec3(0.0);
			inner += sL * smoothstep(0.5, 0.86, luma(sL));
			inner += sR * smoothstep(0.5, 0.86, luma(sR));
			inner += sU * smoothstep(0.5, 0.86, luma(sU));
			inner += sD * smoothstep(0.5, 0.86, luma(sD));
			inner *= 0.25;
			vec3 wL = texture2D(bitmap, clamp(uv + vec2(0.008, 0.0), 0.001, 0.999)).rgb;
			vec3 wR = texture2D(bitmap, clamp(uv + vec2(-0.008, 0.0), 0.001, 0.999)).rgb;
			vec3 outer = (wL * smoothstep(0.48, 0.84, luma(wL)) + wR * smoothstep(0.48, 0.84, luma(wR))) * 0.5;

			float flick = 0.96 + 0.04 * sin(iTime * 53.0) * sin(iTime * 17.3);
			float breath = 0.86 + 0.14 * uBeatPulse;
			float glowAmt = clamp(uNightAmount + uSunsetAmount * 0.4, 0.0, 1.0) * flick * breath;
			vec3 neon = vec3(uNeonR, uNeonG, uNeonB);

			vec3 result = graded;
			result = mix(result, core, lamp * glowAmt);
			result += neon * inner * lamp * 1.15 * glowAmt;
			result += neon * outer * lamp * 0.42 * glowAmt;
			gl_FragColor = vec4(result, 1.0);
		}
	";
}
