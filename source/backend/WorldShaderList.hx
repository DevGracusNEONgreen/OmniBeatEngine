package backend;

/**
 * Names and WebGL1 fragment sources for the VIP world shaders.
 * Sources use FlxRuntimeShader's `#pragma header`, `texture2D`, and `gl_FragColor`.
 * They do not sample any texture besides the camera bitmap.
 */
class WorldShaderList
{
	public static final names:Array<String> = [
		'None',
		'Rain on Glass',
		'Anamorphic Flare',
		'Heat Haze',
		'God Rays',
		'Underwater Caustics'
	];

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

	/** Fragment source for a shader index. None has no source. */
	public static function fragment(index:Int):String
	{
		return switch (clampIndex(index))
		{
			case 1: RAIN;
			case 2: FLARE;
			case 3: HAZE;
			case 4: RAYS;
			case 5: CAUSTICS;
			default: null;
		}
	}

	static final RAIN:String = "
		#pragma header
		uniform float iTime;
		uniform float uIntensity;

		float hash(float n)
		{
			return fract(sin(n) * 43758.5453);
		}

		void main(void)
		{
			vec2 uv = openfl_TextureCoordv;
			float column = floor(uv.x * 54.0);
			float lane = hash(column + 3.0);
			float speed = 0.35 + hash(column) * 0.7;
			float travel = fract(uv.y * 1.15 + iTime * speed + lane);
			float drop = smoothstep(0.0, 0.02, travel) * smoothstep(0.14, 0.02, travel);
			float across = smoothstep(0.16, 0.0, abs(fract(uv.x * 54.0) - 0.5));
			float rain = drop * across;
			vec2 offset = vec2((lane - 0.5) * rain * 0.004, rain * 0.006) * uIntensity;
			vec2 sampleUv = clamp(uv + offset, 0.001, 0.999);
			vec3 col = texture2D(bitmap, sampleUv).rgb;
			float edge = smoothstep(0.55, 1.05, length((uv - 0.5) * vec2(1.2, 1.0)));
			col = mix(col, col * 0.82 + vec3(0.7, 0.76, 0.82) * 0.25, edge * 0.35 * uIntensity);
			col += vec3(0.82, 0.9, 0.98) * rain * 0.55 * uIntensity;
			gl_FragColor = vec4(col, 1.0);
		}
	";

	static final FLARE:String = "
		#pragma header
		uniform float iTime;
		uniform float uIntensity;

		void main(void)
		{
			vec2 uv = openfl_TextureCoordv;
			float shift = (uv.x - 0.5) * 0.006 * uIntensity;
			float r = texture2D(bitmap, clamp(uv + vec2(shift, 0.0), 0.001, 0.999)).r;
			float g = texture2D(bitmap, uv).g;
			float b = texture2D(bitmap, clamp(uv - vec2(shift, 0.0), 0.001, 0.999)).b;
			vec3 col = vec3(r, g, b);
			vec3 streak = vec3(0.0);
			for (int i = 0; i < 7; i++)
			{
				float o = (float(i) - 3.0) * 0.018 * uIntensity;
				vec3 sample = texture2D(bitmap, clamp(uv + vec2(o, 0.0), 0.001, 0.999)).rgb;
				float lum = dot(sample, vec3(0.30, 0.59, 0.11));
				streak += vec3(1.0, 0.93, 0.72) * max(lum - 0.45, 0.0);
			}
			streak *= 0.22;
			float pulse = 0.85 + 0.15 * sin(iTime * 0.7);
			col += streak * pulse * uIntensity;
			gl_FragColor = vec4(col, 1.0);
		}
	";

	static final HAZE:String = "
		#pragma header
		uniform float iTime;
		uniform float uIntensity;

		void main(void)
		{
			vec2 uv = openfl_TextureCoordv;
			float wave = sin(uv.y * 22.0 + iTime * 2.1) * 0.007;
			wave += sin(uv.y * 9.0 - iTime * 1.3 + uv.x * 5.0) * 0.004;
			float lift = sin(uv.x * 14.0 + iTime * 1.6) * 0.003;
			vec2 offset = vec2(wave, lift) * uIntensity;
			vec3 col = texture2D(bitmap, clamp(uv + offset, 0.001, 0.999)).rgb;
			float shimmer = 0.94 + 0.06 * sin(uv.y * 28.0 + iTime * 3.0);
			col *= mix(1.0, shimmer, uIntensity);
			gl_FragColor = vec4(col, 1.0);
		}
	";

	static final RAYS:String = "
		#pragma header
		uniform float iTime;
		uniform float uIntensity;

		void main(void)
		{
			vec2 uv = openfl_TextureCoordv;
			vec3 col = texture2D(bitmap, uv).rgb;
			float diagonal = uv.x * 0.85 + uv.y;
			float shaft = sin(diagonal * 9.0 - iTime * 0.45);
			shaft = smoothstep(0.15, 1.0, shaft);
			float fade = smoothstep(1.25, 0.15, diagonal);
			vec3 light = vec3(1.0, 0.9, 0.62) * shaft * fade * 0.42 * uIntensity;
			col += light;
			gl_FragColor = vec4(col, 1.0);
		}
	";

	static final CAUSTICS:String = "
		#pragma header
		uniform float iTime;
		uniform float uIntensity;

		void main(void)
		{
			vec2 uv = openfl_TextureCoordv;
			float wobble = sin(iTime * 0.9 + uv.y * 8.0) * 0.004 * uIntensity;
			vec2 sampleUv = clamp(uv + vec2(wobble, wobble * 0.6), 0.001, 0.999);
			vec3 col = texture2D(bitmap, sampleUv).rgb;
			float a = sin(uv.x * 16.0 + iTime * 1.2) * sin(uv.y * 14.0 - iTime * 0.8);
			float b = sin((uv.x + uv.y) * 12.0 - iTime * 1.5);
			float net = pow(clamp(a * b, 0.0, 1.0), 2.0);
			col += vec3(0.45, 0.82, 1.0) * net * 0.55 * uIntensity;
			gl_FragColor = vec4(col, 1.0);
		}
	";
}
