shader_type spatial;

uniform vec4 paint : source_color;
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform bool cinema = false;
uniform bool stone = false;
varying vec3 world_at;
varying vec3 local_at;
varying vec3 wall_normal;

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local_at = VERTEX;
	wall_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

float grain(vec2 p) {
	return texture(patina, p).r;
}

// Local dimensions follow the sills and cornices on the street facades.
float shadow_below(float height, float y, float span) {
	float d = height - y;
	return step(0.0, d) * (1.0 - smoothstep(0.0, span, d));
}

void fragment() {
	vec3 n = abs(normalize(wall_normal));
	vec2 p = vec2(n.x > n.z ? world_at.z : world_at.x, world_at.y);
	if (n.y > 0.65) { p = world_at.xz; }
	float cloud = grain(p * 0.074);
	float chalk = grain(p * 0.51);
	float fleck = grain(p * 2.7);
	float rain = grain(p * vec2(0.87, 0.038));
	float stains = smoothstep(0.42, 0.8, rain * 0.64 + cloud * 0.36);
	float damp = 1.0 - smoothstep(0.15, 0.95 + 1.8 * stains, world_at.y);
	vec3 pigment = paint.rgb * (0.50 + 0.52 * cloud + 0.31 * chalk + 0.17 * fleck);
	pigment *= mix(vec3(1.0), vec3(0.42, 0.51, 0.58), damp * 0.86 + stains * 0.42);
	float shade = 1.0;
	if (cinema && n.y < 0.65) {
		shade -= 0.46 * shadow_below(7.98, p.y, 0.77) + 0.26 * shadow_below(7.15, p.y, 0.38);
		shade -= 0.31 * shadow_below(3.18, p.y, 0.42);
		// Darken the recessed bay immediately behind the projecting canopy.
		if (n.z > 0.7 && abs(world_at.z + 15.3) < 0.4) {
			shade -= (1.0 - smoothstep(3.4, 3.8, abs(p.x - 14.75))) * 0.44 * shadow_below(3.2, p.y, 0.87);
		}
	} else if (!cinema && !stone && local_at.z < 0.04 && local_at.z > -0.06) {
		float y = local_at.y;
		float x = abs(local_at.x);
		float pane = abs(mod(x + 1.29, 2.58) - 1.29);
		float side = 1.0 - smoothstep(0.82, 1.19, pane);
		shade -= 0.39 * (shadow_below(9.75,y,0.65) + shadow_below(6.42,y,0.56) + shadow_below(3.18,y,0.58));
		shade -= (0.26 + 0.24 * stains) * side * (shadow_below(3.65,y,0.58) + shadow_below(6.86,y,0.53));
		shade -= 0.38 * smoothstep(3.37, 3.77, x);
	}
	// Broad dressed stone at the cinema, rendered brickwork across the street.
	vec2 size = cinema ? vec2(1.13, 0.54) : vec2(0.50, 0.225);
	if (stone) { size = vec2(0.81, 0.32); }
	vec2 course = p / size;
	course.x += 0.5 * mod(floor(course.y), 2.0);
	vec2 joint = (0.5 - abs(fract(course) - 0.5)) * size;
	vec2 aa = max(fwidth(p), vec2(0.002));
	vec2 edge = 1.0 - smoothstep(vec2(0.002), vec2(0.012) + aa * 0.55, joint);
	float mortar = max(edge.x, edge.y);
	float lip = 1.0 - smoothstep(0.0, 0.01 + aa.y, abs(fract(course.y) * size.y - 0.021));
	float block = grain(floor(course) * 0.317);
	float exposure = cinema || stone ? 0.86 : smoothstep(0.23, 0.69, cloud + 0.28 * stains);
	pigment *= 1.0 + exposure * ((block - 0.5) * 0.39 - 0.54 * mortar + lip * 0.19);
	float haze = smoothstep(9.0, 43.0, length(VERTEX)) * 0.58;
	ALBEDO = pigment * shade * (1.0 - haze);
	EMISSION = vec3(0.036, 0.065, 0.126) * haze;
	ROUGHNESS = clamp(0.85 - 0.47 * stains - 0.25 * damp + 0.14 * mortar, 0.29, 0.91);
	SPECULAR = 0.26;
}
