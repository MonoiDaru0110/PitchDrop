shader_type spatial;
render_mode unshaded;

uniform vec4 rim_color : source_color = vec4(1.0, 0.78, 0.25, 1.0);
uniform float core_white = 0.0;
uniform float surface_time = 0.0;
uniform float granulation = 0.42;

varying vec3 local_dir;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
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
	return mix(
		mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
		mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y),
		f.z
	);
}

float fbm(vec3 p) {
	float v = 0.0;
	v += 0.55 * noise3(p);
	v += 0.30 * noise3(p * 2.3 + 4.1);
	v += 0.15 * noise3(p * 4.8 - 2.7);
	return v;
}

void vertex() {
	local_dir = normalize(VERTEX);
}

void fragment() {
	// 3D solar granulation & dark sunspot convection pattern
	vec3 p = local_dir * 4.6 + vec3(surface_time * 0.12, -surface_time * 0.08, surface_time * 0.10);
	float cells = fbm(p);
	float fine = noise3(local_dir * 11.0 - vec3(surface_time * 0.2));
	float pattern = cells * 0.72 + fine * 0.28;

	// Darken cooler convection troughs / sunspots and brighten hot incandescent plasma ridges
	float shade = mix(1.0, mix(0.45, 1.55, smoothstep(0.28, 0.75, pattern)), granulation);
	float hot_ridge = smoothstep(0.64, 0.92, pattern) * granulation;
	vec3 surf_col = rim_color.rgb * shade * 1.25 + vec3(1.0, 0.94, 0.76) * (hot_ridge * 0.55);

	float n_dot_v = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// Bright fiery chromosphere rim glow
	float limb_glow = pow(1.0 - n_dot_v, 2.4);
	surf_col += vec3(1.0, 0.62, 0.18) * (limb_glow * 0.95);

	float center_facing = pow(n_dot_v, 2.2);
	vec3 white_hot = vec3(1.0, 0.98, 0.94);
	ALBEDO = mix(surf_col, white_hot, clamp(center_facing * core_white, 0.0, 1.0));
}
