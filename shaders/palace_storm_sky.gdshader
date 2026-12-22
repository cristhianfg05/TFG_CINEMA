shader_type sky;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;

void sky() {
	float h = max(EYEDIR.y, 0.0);
	vec2 p = EYEDIR.xz / (0.32 + h);
	float mass = texture(clouds, p * 0.54).r * 0.76 + texture(clouds, p * 1.94).r * 0.24;
	float breaks = smoothstep(0.27, 0.82, mass);
	vec3 haze = vec3(0.064, 0.11, 0.19) * exp(-4.2 * h);
	COLOR = haze + mix(vec3(0.0015, 0.003, 0.011), vec3(0.032, 0.059, 0.13), breaks) * (1.0 - h * 0.65);
}
