shader_type spatial;

uniform vec2 dimensions;

// Distances in metres keep the woven borders the same width in every passage.
float stripe(float distance_to_line, float width, float feather) {
	return 1.0 - smoothstep(width, width + feather, abs(distance_to_line));
}

void fragment() {
	vec2 p = (UV - 0.5) * dimensions;
	vec2 edge = 0.5 * dimensions - abs(p);
	float border = min(edge.x, edge.y);
	float feather = min(0.06, max(fwidth(p.x), fwidth(p.y)));
	vec3 wine = vec3(0.215, 0.024, 0.037);
	vec3 gold = vec3(0.66, 0.34, 0.10);
	vec2 lattice = abs(fract(vec2(p.x + p.y, p.x - p.y) * 1.6) - 0.5);
	float weave = stripe(max(lattice.x, lattice.y) - 0.42, 0.025, feather);
	vec3 cloth = wine * (1.0 - 0.18 * weave);
	if (border < 0.22) {
		cloth = wine * 0.46;
	}
	float trim = max(stripe(border - 0.045, 0.016, feather), stripe(border - 0.19, 0.009, feather));
	float diamond = abs(edge.x - 0.12) + abs(mod(p.y + 0.24, 0.48) - 0.24);
	trim = max(trim, stripe(diamond - 0.055, 0.009, feather));
	ALBEDO = mix(cloth, gold, trim);
	ROUGHNESS = 1.0;
}
