shader_type spatial;
render_mode unshaded;

uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void fragment() {
	vec3 ink = texture(art, UV).rgb;
	// A shallow pool of light below each picture rail and a faint moving
	// reflection in the glazing. Keep the titles at the bottom legible.
	float wash = exp(-UV.y * 3.0) * (1.0 - 2.1 * pow(abs(UV.x - 0.5), 2.0));
	float angle = dot(VIEW, normalize(TANGENT));
	float stripe = UV.x + UV.y * 0.45 + angle * 0.53;
	float glass = 1.0 - smoothstep(0.02, 0.18, abs(stripe - 0.58));
	ALBEDO = ink * (0.78 + wash * vec3(0.56, 0.44, 0.32))
		+ vec3(0.045, 0.032, 0.018) * wash + glass * 0.022;
}
