shader_type spatial;
render_mode unshaded;

varying vec3 local_at;
varying float building;
void vertex() {
	local_at = VERTEX;
	building = MODEL_MATRIX[3].x + MODEL_MATRIX[3].z * 0.17;
}
void fragment() {
	bool shop = local_at.y < 3.0;
	float pitch = shop ? 1.66 : 2.58;
	float column = round((local_at.x - (shop ? 0.83 : 0.0)) / pitch);
	float row = floor(local_at.y / 3.2);
	vec2 pane = vec2(local_at.x - column * pitch - (shop ? 0.83 : 0.0),
		local_at.y - (shop ? 1.54 : (row == 1.0 ? 4.72 : 7.93)));
	float seed = fract(sin(dot(vec3(column, row, building), vec3(23.4, 17.1, 41.3))) * 571.0);
	float curtains = smoothstep(0.24, 0.56, abs(pane.x) + 0.09 * pane.y);
	float fabric = mix(1.0, 0.45 + 0.18 * cos(pane.x * 46.0), curtains);
	float light = exp(-1.37 * length(pane - vec2(0.23 - seed * 0.5, 0.38)));
	vec3 indoor = mix(vec3(1.0, 0.37, 0.08), vec3(1.0, 0.75, 0.36), seed);
	float glow = smoothstep(0.42, 0.78, seed) * (0.26 + light * 1.13) * fabric;
	if (shop) {
		// Dim displays with a closed blind and a reflected strip of streetlight.
		glow *= (0.32 + 0.14 * sin(local_at.y * 35.0)) * smoothstep(-0.75, 0.45, pane.y);
	}
	float reflection = exp(-15.0 * abs(pane.x + pane.y * 0.18 - VIEW.x * 0.65));
	ALBEDO = vec3(0.014, 0.032, 0.072) * (0.80 + 0.43 * pane.y) + indoor * glow
		+ vec3(0.13, 0.15, 0.17) * reflection * (shop ? 0.8 : 0.24);
}
