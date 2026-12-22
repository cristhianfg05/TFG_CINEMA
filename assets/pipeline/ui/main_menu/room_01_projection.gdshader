shader_type canvas_item;
render_mode unshaded;

uniform float image_opacity : hint_range(0.0, 1.0) = 0.55;

// A still from the game, with a soft projected edge and sparse floating dust.
float random_cell(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec4 still = texture(TEXTURE, UV);
	vec2 field = UV * vec2(52.0, 34.0) + vec2(TIME * 0.24, -TIME * 0.16);
	vec2 cell = floor(field);
	vec2 local = fract(field) - vec2(random_cell(cell + 8.1), random_cell(cell + 24.7));
	float seed = random_cell(cell + 37.5);
	float mote = step(0.955, seed) * (1.0 - smoothstep(0.025, 0.11, length(local)));
	mote *= 0.55 + 0.45 * sin(TIME * 0.85 + seed * 20.0);
	float edge = smoothstep(0.0, 0.22, UV.x);
	edge *= 1.0 - smoothstep(0.80, 1.0, UV.x);
	edge *= smoothstep(0.0, 0.16, UV.y) * (1.0 - smoothstep(0.82, 1.0, UV.y));
	vec3 image_color = still.rgb * vec3(1.08, 1.04, 0.96);
	float luminance = dot(image_color, vec3(0.2126, 0.7152, 0.0722));
	image_color = mix(image_color, vec3(luminance), 0.22);
	image_color += mote * vec3(0.70, 0.52, 0.28) * 0.34;
	COLOR = vec4(image_color, still.a * edge * image_opacity);
}
