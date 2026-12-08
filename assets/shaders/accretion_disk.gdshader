shader_type spatial;
render_mode unshaded, cull_disabled, blend_add;

uniform float spin_time = 0.0;
uniform float intensity = 1.0;
uniform float inner_radius = 0.24;
uniform float outer_radius = 0.49;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p);
	float angle = atan(p.y, p.x);

	// Annulus mask
	float ring = smoothstep(inner_radius, inner_radius + 0.03, r) * (1.0 - smoothstep(outer_radius - 0.12, outer_radius, r));

	// Swirling relativistic plasma bands (faster near inner edge)
	float omega = spin_time * (2.6 / max(r, 0.12));
	float bands = 0.55 + 0.45 * sin(angle * 3.0 + omega + r * 28.0);
	float streaks = 0.65 + 0.35 * sin(angle * 7.0 - omega * 1.4 + r * 42.0);
	float heat = clamp((1.0 - (r - inner_radius) / max(outer_radius - inner_radius, 0.01)), 0.0, 1.0);

	vec3 hot_inner = vec3(1.0, 0.94, 0.78);
	vec3 mid_orange = vec3(1.0, 0.48, 0.10);
	vec3 outer_red = vec3(0.55, 0.12, 0.04);
	vec3 col = mix(outer_red, mid_orange, smoothstep(0.0, 0.55, heat));
	col = mix(col, hot_inner, smoothstep(0.55, 1.0, heat));

	float alpha = ring * bands * streaks * intensity;
	ALBEDO = col * (1.2 + heat * 0.8);
	ALPHA = clamp(alpha, 0.0, 1.0);
}
