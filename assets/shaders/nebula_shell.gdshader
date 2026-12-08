shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 inner_color : source_color = vec4(0.18, 0.88, 0.86, 1.0);
uniform vec4 mid_color : source_color = vec4(0.95, 0.54, 0.18, 1.0);
uniform vec4 outer_color : source_color = vec4(0.82, 0.18, 0.48, 1.0);
uniform vec4 deep_color : source_color = vec4(0.38, 0.24, 0.85, 1.0);
uniform float spin_time = 0.0;
uniform float opacity = 0.38;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3d(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0, 0, 0));
	float n100 = hash31(i + vec3(1, 0, 0));
	float n010 = hash31(i + vec3(0, 1, 0));
	float n110 = hash31(i + vec3(1, 1, 0));
	float n001 = hash31(i + vec3(0, 0, 1));
	float n101 = hash31(i + vec3(1, 0, 1));
	float n011 = hash31(i + vec3(0, 1, 1));
	float n111 = hash31(i + vec3(1, 1, 1));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	v += 0.55 * noise3d(p);
	v += 0.30 * noise3d(p * 2.15 + 3.7);
	v += 0.15 * noise3d(p * 4.40 + 7.1);
	return v;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = abs(dot(n, v));
	float rim_ring = smoothstep(0.02, 0.25, ndotv) * (1.0 - smoothstep(0.40, 0.94, ndotv) * 0.58);

	// Two independent warped filament layers for multi-colored overlapping nebula clouds
	vec3 p1 = n * 3.1 + vec3(spin_time * 0.05, -spin_time * 0.03, spin_time * 0.04);
	vec3 p2 = n * 3.8 + vec3(-spin_time * 0.04, spin_time * 0.05, -spin_time * 0.02) + vec3(5.2, 1.8, 9.4);
	float fil_a = fbm(p1);
	float fil_b = fbm(p2 + vec3(fil_a * 1.4));

	float wisp_a = smoothstep(0.30, 0.76, fil_a);
	float wisp_b = smoothstep(0.34, 0.78, fil_b);

	// Blend 4 distinct gas colors across the two overlapping filament patterns
	vec3 col_a = mix(inner_color.rgb, mid_color.rgb, smoothstep(0.30, 0.75, fil_a));
	vec3 col_b = mix(deep_color.rgb, outer_color.rgb, smoothstep(0.30, 0.75, fil_b));
	vec3 col = col_a * (0.45 + wisp_a * 0.95) + col_b * (0.35 + wisp_b * 0.90);

	float combined_wisps = clamp(max(wisp_a, wisp_b) * 0.75 + (wisp_a * wisp_b) * 0.65, 0.0, 1.0);
	ALBEDO = col;
	ALPHA = clamp(rim_ring * combined_wisps * opacity, 0.0, 1.0);
}
