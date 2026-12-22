shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float curvature : hint_range(0.0, 0.15) = 0.055;
uniform float scanline_strength : hint_range(0.0, 0.5) = 0.18;
uniform float warmth : hint_range(0.0, 1.0) = 0.65;
uniform float vignette_strength : hint_range(0.0, 0.8) = 0.28;
uniform float edge_wear : hint_range(0.0, 1.0) = 0.32;
uniform float grain_strength : hint_range(0.0, 0.04) = 0.006;
uniform float chromatic_pixels : hint_range(0.0, 2.0) = 0.65;
uniform float screen_inset : hint_range(0.0, 0.08) = 0.0;

float hash21(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
    vec2 p = SCREEN_UV * 2.0 - 1.0;
    // Curvature is zero at the crosshair, keeping aiming aligned with the ray.
    vec2 warped = p * (1.0 + curvature * p.yx * p.yx);
    vec2 uv = warped * (0.5 / (1.0 - 2.0 * screen_inset)) + 0.5;
    float source_mask = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
    float edge = max(abs(p.x), abs(p.y));
    vec2 split = vec2(chromatic_pixels * SCREEN_PIXEL_SIZE.x * pow(edge, 3.0), 0.0);
    vec3 col = texture(screen_texture, uv).rgb;
    col.r = texture(screen_texture, uv + split).r;
    col.b = texture(screen_texture, uv - split).b;
    // Burgundy blacks and aged gold highlights without lifting the whole room.
    col = mix(col, col * vec3(1.09, 0.99, 0.70), warmth);
    float lines = min(360.0, 0.40 / SCREEN_PIXEL_SIZE.y);
    float scan = 0.5 + 0.5 * cos(SCREEN_UV.y * lines * 6.283185);
    col *= 1.0 - scanline_strength * scan;
    col *= 1.0 - vignette_strength * pow(clamp(length(p) / 1.4142, 0.0, 1.0), 2.6);
    float noise = hash21(floor(FRAGCOORD.xy) + floor(TIME * 12.0));
    col += (noise - 0.5) * grain_strength;
    // A slow, broad brightness band, never a flashing full-screen strobe.
    float band = exp(-pow((fract(SCREEN_UV.y + TIME * 0.025) - 0.5) / 0.045, 2.0));
    col *= 1.0 + band * 0.025;
    col *= source_mask;
    // Rounded glass mask, anti-aliased independently of output resolution.
    vec2 q = abs(warped) - vec2(0.87, 0.83);
    float dist = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 0.13;
    float aa = max(fwidth(dist), 0.001);
    float mask = 1.0 - smoothstep(-aa, aa, dist);
    float rim = exp(-abs(dist + 0.012) * 180.0);
    float dust = pow(hash21(floor(SCREEN_UV * vec2(1100.0, 650.0))), 24.0);
    float wear = smoothstep(0.80, 0.99, edge) * dust * edge_wear;
    col += vec3(0.23, 0.15, 0.025) * (wear + rim * 0.18);
    COLOR = vec4(max(col, vec3(0.0)) * mask, 1.0);
}
