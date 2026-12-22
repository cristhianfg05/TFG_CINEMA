shader_type spatial;
render_mode unshaded, fog_disabled;

uniform float aspect = 2.4;
uniform float screen_height = 5.0;
uniform vec3 tint : source_color = vec3(1.0, 0.6, 0.25);
uniform float power : hint_range(0.0, 1.0) = 0.0;

float noise_at(vec2 p) {
	vec3 a = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float line_at(float d, float half_width, float aa) {
	return 1.0 - smoothstep(half_width - aa, half_width + aa, abs(d));
}

void vertex() {
	// BoxMesh packs six faces into its UV atlas. Map the entire front or back face.
	UV = VERTEX.xy / (vec2(aspect, 1.0) * screen_height) + 0.5;
}

void fragment() {
	// Optical film weave and a rolling band. Keep the whole frame's exposure steady.
	float frame = floor(TIME * 18.0);
	float aa = max(fwidth(UV.y) * 0.65, 0.0007);
	float interference = mix(1.0, 0.38, power);
	float band = 1.0 - smoothstep(0.0, 0.10, abs(fract(UV.y + TIME * 0.16) - 0.5));
	float row = noise_at(vec2(floor(UV.y * 155.0), frame));
	vec2 p = (UV - 0.5) * vec2(aspect, 1.0);
	p.x += ((row - 0.5) * band * 0.033 + (noise_at(vec2(frame, 7.0)) - 0.5) * 0.004) * interference;
	float r = length(p);
	float angle = atan(p.y, p.x + 0.00001);
	vec2 edge = abs(UV - 0.5) * 2.0;
	float vignette = clamp(1.0 - dot(edge, edge) * 0.42, 0.15, 1.0);
	vec3 paper = mix(vec3(0.55, 0.50, 0.40), tint, power * 0.68);
	vec3 ink = paper * 0.14;
	float rays = pow(abs(cos(angle * 10.0 + TIME * 0.14)), 5.0);
	vec3 image = paper * (0.75 + power * (0.08 + 0.12 * rays));

	// Registration marks of a film leader, drawn in screen-height units.
	float rings = line_at(r - 0.31, 0.004, aa) + line_at(r - 0.335, 0.002, aa);
	float guides = max(line_at(p.x, 0.0016, aa), line_at(p.y, 0.0016, aa));
	float border = line_at(max(edge.x, edge.y) - 0.92, 0.003, aa * 2.0);
	image = mix(image, ink, 0.42 * rings + 0.25 * guides + 0.38 * border);
	float wings = line_at(abs(p.y) - 0.038, 0.004, aa) * smoothstep(0.36, 0.39, abs(p.x))
		* (1.0 - smoothstep(0.62, 0.87, abs(p.x)));
	image = mix(image, ink, wings * 0.75 * power);

	// Six reel apertures, folded onto one sector to avoid per-hole loops.
	float sector = mod(angle + TIME * 0.46 + PI / 6.0, PI / 3.0) - PI / 6.0;
	float hole = length(vec2(cos(sector), sin(sector)) * r - vec2(0.157, 0.0));
	float reel = 1.0 - smoothstep(0.245 - aa, 0.245 + aa, r);
	reel *= smoothstep(0.055 - aa, 0.055 + aa, hole) * smoothstep(0.022 - aa, 0.022 + aa, r);
	reel -= line_at(r - 0.227, 0.004, aa) + line_at(r - 0.052, 0.004, aa);
	image = mix(image, ink, clamp(reel, 0.0, 1.0) * power);

	float grain = noise_at(floor(UV * vec2(aspect, 1.0) * 320.0) + frame);
	float scratch_x = noise_at(vec2(floor(TIME * 2.0), 19.0)) + 0.002 * sin(TIME * 12.0 + UV.y);
	float scratch = line_at(UV.x - scratch_x, 0.0006, aa / aspect);
	image *= 1.0 + interference * ((grain - 0.5) * 0.48 + (row - 0.5) * 0.14 - band * 0.21 + scratch * 0.38);
	ALBEDO = image * vignette;
}
