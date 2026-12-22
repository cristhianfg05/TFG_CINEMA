shader_type spatial;

// All printed surfaces of document_sheet.glb share the same local space, without UVs.
uniform sampler2D stationery : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

void vertex() {
	UV = VERTEX.xz / vec2(0.40, 0.54) + 0.5;
}

void fragment() {
	vec3 paper = texture(stationery, UV).rgb;
	vec2 edge = min(UV, 1.0 - UV);
	float wear = 1.0 - smoothstep(0.0, 0.065, min(edge.x, edge.y));
	float crease = UV.y - 0.51 + 0.026 * UV.x;
	float fold = smoothstep(-0.027, 0.0, crease) - smoothstep(0.0, 0.016, crease);
	paper *= 1.0 - wear * vec3(0.15, 0.26, 0.38) - fold * 0.13;
	ALBEDO = paper;
	ROUGHNESS = 0.96;
	SPECULAR = 0.10;
	// Keep the sheet recognizable in the unlit aisles without washing out its ink.
	EMISSION = paper * 0.17;
}
