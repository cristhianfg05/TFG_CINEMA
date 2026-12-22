shader_type spatial;
uniform vec4 base_color : source_color;
uniform float elapsed;
uniform float marquee;
varying vec3 world_at;

float hash(vec2 p) {
	vec3 p3 = fract(p.xyx * vec3(0.1031, 0.11369, 0.13787));
	p3 += dot(p3, p3.yzx + 19.19);
	return fract((p3.x + p3.y) * p3.z);
}

float water(vec2 pos) {
	vec2 p = floor(pos);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(pos));
	return mix(mix(hash(p), hash(p + vec2(1.0, 0.0)), f.x),
		mix(hash(p + vec2(0.0, 1.0)), hash(p + 1.0), f.x), f.y);
}

float ripples(vec2 pos) {
	vec2 cell = floor(pos);
	float seed = hash(cell);
	float t = fract(seed * 71.0 + elapsed * (1.35 + seed));
	vec2 center = 0.27 + 0.46 * vec2(seed, hash(cell + 23.8));
	float r = length(fract(pos) - center);
	float ring = abs(r - t * 0.255);
	return (1.0 - smoothstep(0.0, 0.024, ring)) * (1.0 - t);
}

// Project a light's mirror position onto the road and stretch its glint
// along the sightline. Broken bands suggest rough water instead of glass.
float glint(vec3 eye, vec3 lamp, vec2 p, float width) {
	vec2 ray = lamp.xz - eye.xz;
	float along = dot(p - eye.xz, ray) / max(dot(ray,ray), 0.01);
	vec2 lateral = p - eye.xz - along * ray;
	float peak = eye.y / (eye.y + lamp.y);
	float d = (along - peak) * 4.3;
	return exp(-dot(lateral,lateral) / (width * width) - d*d) * smoothstep(0.0, 0.11, along);
}

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_at.xz;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;
	float distance_to_eye = length(world_at - eye);
	float close_up = 1.0 - smoothstep(3.0, 12.0, distance_to_eye);
	float rough = water(p * vec2(16.0, 95.0) + vec2(sin(elapsed + p.y), 0.7 * sin(elapsed * 2.0 + p.x)));
	float wet = smoothstep(0.04, 0.9, 0.58 + 0.26 * sin(p.x * 2.7 + sin(p.y * 4.0)) + 0.28 * cos(p.y * 3.7 + p.x) + 0.19 * rough);
	float exposed = 1.0 - step(-16.42, p.y) * step(11.18, p.x) * step(p.x, 18.31);
	float drops = close_up * exposed * (ripples(p * 2.25) + 0.52 * ripples(p * 2.82 + 6.35));
	vec2 shimmer = p + (rough - 0.5) * vec2(0.37, 0.18);
	float gold = glint(eye, vec3(14.75, 3.0, -16.2), shimmer, 0.48) * 0.34;
	gold += marquee * glint(eye, vec3(14.75, 4.75, -15.85), shimmer, 1.4);
	for (int i = 0; i < 3; i++) {
		gold += glint(eye, vec3(-18.0 + float(i) * 15.1, 4.35, -32.1), shimmer, 0.53);
	}
	float grazing = pow(1.0 - clamp(dot(VIEW, NORMAL), 0.0, 1.0), 3.0);
	ALBEDO = base_color.rgb * (0.60 - 0.34 * wet);
	ROUGHNESS = mix(0.49, 0.22, wet);
	SPECULAR = 0.24;
	EMISSION = vec3(0.08, 0.16, 0.29) * (wet * grazing * 0.65 + drops * 0.55)
		+ vec3(1.0, 0.48, 0.135) * gold * (0.018 + wet * rough * rough * 0.82 + drops);
}
