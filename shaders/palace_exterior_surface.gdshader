shader_type spatial;
uniform vec4 base_color : source_color = vec4(0.7, 0.62, 0.5, 1.0);
uniform float wear : hint_range(0.0, 0.15) = 0.035;
varying vec3 world_at;
float hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
void vertex() { world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float patch = hash(floor(world_at * 1.7));
	float fine = hash(floor(world_at * 19.0));
	ALBEDO = base_color.rgb * (1.0 - wear * (patch * 0.7 + fine * 0.3));
	ROUGHNESS = 0.9;
}
