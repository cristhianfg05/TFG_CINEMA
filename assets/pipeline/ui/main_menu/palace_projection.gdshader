shader_type canvas_item;
render_mode unshaded;

// The main menu's curtain and projector are drawn without additional textures.
// Coordinates come from the real button layout, including narrow viewports.
uniform vec2 source_uv = vec2(0.345, 0.435);
uniform vec2 canvas_size = vec2(1920.0, 1080.0);

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float aspect = canvas_size.x / canvas_size.y;
	vec3 color = vec3(0.033, 0.022, 0.027);

	// Broad burgundy velvet folds, fading into the menu instead of framing it.
	float curtain_x = uv.x + 0.010 * sin(uv.y * 3.2 + 0.4);
	float folds = sin(curtain_x * 177.0 + 0.22 * sin(uv.y * 4.0));
	float velvet = pow(0.5 + 0.5 * folds, 1.9);
	float seam = pow(0.5 + 0.5 * sin(curtain_x * 177.0 + 1.15), 9.0);
	float curtain_light = 0.26 + 0.74 * exp(-pow((uv.y - 0.49) * 2.4, 2.0));
	vec3 curtain = (vec3(0.075, 0.012, 0.023) + vec3(0.225, 0.027, 0.040) * velvet) * curtain_light;
	curtain *= 1.0 - 0.72 * seam;
	float curtain_mask = 1.0 - smoothstep(0.072, 0.155, curtain_x);
	color = mix(color, curtain, curtain_mask);

	// A soft cone: a warm origin with a long, dark falloff towards the screen.
	vec2 ray = vec2((uv.x - source_uv.x) * aspect, uv.y - source_uv.y);
	float forward = smoothstep(-0.003, 0.010, ray.x);
	float spread = 0.012 + max(ray.x, 0.0) * 0.39;
	float cone = 1.0 - smoothstep(0.05, 1.0, abs(ray.y + ray.x * 0.075) / spread);
	float shimmer = 0.985 + 0.015 * sin(TIME * 0.7);
	float light = cone * exp(-max(ray.x, 0.0) * 5.0) * forward * shimmer;
	float dust = grain(floor(uv * canvas_size * 0.65) + floor(TIME * 8.0) * vec2(1.0, 0.0));
	color += vec3(0.64, 0.33, 0.13) * light * (0.88 + dust * 0.12);
	float source_glow = exp(-length(ray * vec2(1.0, 1.5)) * 70.0);
	color += vec3(0.19, 0.085, 0.025) * source_glow;

	float vignette = smoothstep(0.30, 0.92, length((uv - vec2(0.47, 0.47)) * vec2(1.0, 1.15)));
	color *= 1.0 - vignette * 0.70;
	color += (grain(floor(uv * canvas_size)) - 0.5) * 0.007;
	COLOR = vec4(max(color, vec3(0.0)), 1.0);
}
