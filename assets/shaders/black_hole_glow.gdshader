shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform float bh_scale = 1.0;
uniform float evap_progress = 0.0;
uniform float spin_time = 0.0;
uniform float intensity = 1.0;

vec2 glow_channel(vec2 p, float shimmer) {
	float d = length(p * vec2(0.85, 1.05)) * 2.0;
	float ring_glow = exp(-pow((d - 0.34) * 5.5, 2.0)) * 0.42;
	float disk_band = exp(-abs(p.y) * 10.5) * exp(-abs(p.x) * 2.0) * 0.32;
	return vec2(ring_glow * (0.55 + 0.75 * shimmer), disk_band * (0.65 + 0.35 * shimmer));
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) / max(bh_scale, 0.001);
	// Match the tilted disk aspect
	float angle = atan(p.y, p.x);
	float shimmer = 0.50 + 0.50 * sin(angle * 2.0 + spin_time * 2.8) * cos(angle * 3.0 - spin_time * 1.9);

	float ca_strength = pow(smoothstep(0.15, 1.0, evap_progress), 1.45);
	vec2 ca_shift = normalize(p + vec2(0.0001)) * (ca_strength * 0.14);

	vec2 g_r = glow_channel(p + ca_shift, shimmer);
	vec2 g_g = glow_channel(p, shimmer);
	vec2 g_b = glow_channel(p - ca_shift, shimmer);

	vec3 lavender_glow = vec3(0.76, 0.72, 0.95);
	vec3 warm_disk = vec3(1.00, 0.86, 0.78);
	vec3 col = lavender_glow * vec3(g_r.x, g_g.x, g_b.x) + warm_disk * vec3(g_r.y, g_g.y, g_b.y);

	float edge_fade = 1.0 - smoothstep(0.40, 0.50, length(UV - vec2(0.5)));
	float max_glow = max(g_r.x + g_r.y, max(g_g.x + g_g.y, g_b.x + g_b.y));
	float alpha = clamp(max_glow * edge_fade * intensity, 0.0, 1.0);

	ALBEDO = col * intensity;
	ALPHA = alpha;
}
