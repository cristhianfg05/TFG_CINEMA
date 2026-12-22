shader_type spatial;
render_mode unshaded;

uniform sampler2D lettering : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

float grain(vec2 point) {
	vec3 p = fract(vec3(point.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float dust(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(mix(grain(cell), grain(cell + vec2(1, 0)), blend.x),
		mix(grain(cell + vec2(0, 1)), grain(cell + vec2(1, 1)), blend.x), blend.y);
}

void fragment() {
	vec2 pixels = UV * vec2(textureSize(lettering, 0));
	// Fade the finest chalk grains before they shimmer when seen from the door.
	float detail = 1.0 - smoothstep(1.0, 5.0, length(fwidth(pixels)));
	float tooth = mix(0.5, grain(floor(pixels)), detail);
	vec2 wipe = pixels * vec2(0.004, 0.022);
	wipe.y += sin(0.9 * wipe.x) + 0.38 * sin(2.2 * wipe.x + wipe.y * 0.4);
	float haze = dust(wipe) * 0.65 + dust(wipe * vec2(1.5, 6.0)) * 0.35;
	vec3 slate = vec3(0.010, 0.032, 0.027) + vec3(0.028, 0.031, 0.029) * haze * haze;
	vec2 jitter = vec2(dust(pixels * 0.083), dust(pixels.yx * 0.067)) - 0.5;
	vec2 uv = UV + (jitter * 2.8 + (tooth - 0.5) * 1.7) / vec2(textureSize(lettering, 0));
	vec3 marks = texture(lettering, uv).rgb;
	float pressure = 0.55 + 0.44 * dust(pixels * 0.09) + (tooth - 0.5) * 0.63;
	vec2 offset = (UV - vec2(0.50, -0.02)) * vec2(1.6, 0.94);
	float lamp = exp(-2.2 * dot(offset, offset));
	ALBEDO = slate * (0.65 + lamp + tooth * 0.25) + marks * pressure * (0.87 + lamp * 0.35);
}
