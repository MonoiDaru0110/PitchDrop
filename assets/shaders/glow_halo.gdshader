shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 glow_color : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform float intensity = 1.6;
uniform float spike_strength = 0.0;
uniform float corona_time = 0.0;
uniform float turbulence = 0.45;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float d = length(p) * 2.0;
	float angle = atan(p.y, p.x);

	// Subtle, smooth atmospheric solar bloom (clean radial falloff without spiky artifacts)
	float wisp1 = 0.5 + 0.5 * sin(angle * 3.0 + corona_time * 0.45 + d * 2.5);
	float wisp2 = 0.5 + 0.5 * cos(angle * 5.0 - corona_time * 0.35 + d * 3.0);
	float wisp = mix(1.0, 0.85 + 0.25 * (wisp1 * 0.6 + wisp2 * 0.4), turbulence);

	float core_hot = exp(-d * 5.2) * 0.85;
	float inner_glow = exp(-d * 3.0) * 0.52;
	float outer_aura = exp(-d * 1.65) * 0.22 * wisp;

	// Sharp 4-point diffraction spikes for the white dwarf
	float sx = exp(-abs(p.y) * 58.0) * exp(-abs(p.x) * 6.5);
	float sy = exp(-abs(p.x) * 58.0) * exp(-abs(p.y) * 6.5);
	float spikes = (sx + sy) * spike_strength;

	float fade_edge = 1.0 - smoothstep(0.55, 1.0, d);
	vec3 hot_white = vec3(1.0, 0.96, 0.88);
	vec3 bloom_rgb = hot_white * (core_hot * 0.95 + spikes * 1.3) + glow_color.rgb * (inner_glow + outer_aura);
	float alpha = clamp((core_hot + inner_glow + outer_aura + spikes) * fade_edge, 0.0, 1.0);

	ALBEDO = bloom_rgb * intensity;
	ALPHA = alpha * glow_color.a;
}
