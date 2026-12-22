shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec2 source_uv = vec2(0.345, 0.435);
uniform vec2 canvas_size = vec2(1920.0, 1080.0);
uniform vec4 image_rect = vec4(0.42, 0.15, 0.535, 0.67);
uniform float beam_intensity : hint_range(0.0, 1.0) = 0.62;

void fragment() {
	vec2 uv = UV;
	float aspect = canvas_size.x / canvas_size.y;
	vec2 ray = vec2((uv.x - source_uv.x) * aspect, uv.y - source_uv.y);
	float spread = 0.025 + max(ray.x, 0.0) * 0.39;
	float cone = 1.0 - smoothstep(0.08, 1.0, abs(ray.y + ray.x * 0.075) / spread);
	float distance_fade = exp(-max(ray.x, 0.0) * 1.35);
	float bounds = smoothstep(image_rect.x, image_rect.x + 0.035, uv.x);
	bounds *= 1.0 - smoothstep(image_rect.x + image_rect.z - 0.04, image_rect.x + image_rect.z, uv.x);
	bounds *= smoothstep(image_rect.y, image_rect.y + 0.03, uv.y);
	bounds *= 1.0 - smoothstep(image_rect.y + image_rect.w - 0.03, image_rect.y + image_rect.w, uv.y);
	float strength = cone * distance_fade * bounds * (0.96 + 0.04 * sin(TIME * 0.7));
	COLOR = vec4(vec3(0.52, 0.29, 0.11), strength * beam_intensity);
}
