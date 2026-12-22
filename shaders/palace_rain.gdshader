shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform float elapsed;
varying float strength;
varying vec3 tint;

void vertex() {
	// Each MultiMesh instance anchors a vertical column. Its phase, velocity
	// and streak length are independent, with a shared light crosswind.
	vec3 center = MODEL_MATRIX[3].xyz;
	float t = fract(INSTANCE_CUSTOM.x + elapsed * (0.52 + INSTANCE_CUSTOM.y * 0.32));
	center.y = 14.0 - t * 14.16;
	center.x += 1.45 * (t - 0.5) + 0.12 * sin(elapsed * 1.7 + center.z);
	vec3 to_eye = CAMERA_POSITION_WORLD - center;
	float dist = length(to_eye);
	vec3 fall = normalize(vec3(0.103, -1.0, 0.0));
	vec3 across = normalize(cross(to_eye, fall));
	float width = clamp(0.0021 * dist, 0.005, 0.024);
	vec3 at = center + across * VERTEX.x * width + fall * VERTEX.y * (0.16 + INSTANCE_CUSTOM.z * 0.23);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	float lamp = 1.0 - smoothstep(0.0, 4.7, length(center - vec3(14.75, 3.0, -16.2)));
	tint = mix(vec3(0.49, 0.71, 1.0), vec3(1.0, 0.79, 0.54), lamp);
	strength = smoothstep(0.55, 2.2, dist) * (1.0 - smoothstep(10.0, 29.0, dist))
		* (0.13 + 0.21 * INSTANCE_CUSTOM.w + 0.19 * lamp);
	if (center.z > -16.44 && center.x > 11.12 && center.x < 18.38 && center.y < 3.55) {
		strength = 0.0;
	}
}

void fragment() {
	ALBEDO = tint;
	ALPHA = strength * (1.0 - abs(UV.y * 2.0 - 1.0)) * (1.0 - abs(UV.x * 2.0 - 1.0));
}
