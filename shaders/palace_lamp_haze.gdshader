shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

void vertex() {
	// Face the eye but retain depth testing behind the railings and walls.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV - 0.5;
	float halo = exp(-12.0 * length(p)) + 0.84 * exp(-44.0 * length(p));
	float cone = smoothstep(-0.02, 0.04, p.y) * (1.0 - smoothstep(0.02, 0.50, p.y));
	cone *= 1.0 - smoothstep(0.0, 0.06 + max(0.0, p.y) * 0.72, abs(p.x));
	ALBEDO = vec3(1.0, 0.52, 0.18);
	ALPHA = 0.42 * halo + 0.105 * cone;
}
