shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float dot_size : hint_range(2.0, 8.0) = 3.0;
uniform float grid_strength : hint_range(0.0, 0.5) = 0.10;
uniform float subpixel_tint : hint_range(0.0, 0.3) = 0.04;
uniform float chromatic_aberration : hint_range(0.0, 0.01) = 0.0010;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.45;
uniform float dither_strength : hint_range(0.0, 0.2) = 0.024;
uniform float color_levels : hint_range(8.0, 64.0) = 40.0;
uniform float contrast : hint_range(0.8, 1.6) = 1.12;
uniform float prism_collapse : hint_range(0.0, 1.0) = 0.0;
uniform float ui_hidden_vignette : hint_range(0.0, 1.0) = 0.0;
uniform float motion_blur : hint_range(0.0, 1.0) = 0.0;

float bayer4x4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int idx = x + y * 4;
	float m[16] = float[16](
		 0.0,  8.0,  2.0, 10.0,
		12.0,  4.0, 14.0,  6.0,
		 3.0, 11.0,  1.0,  9.0,
		15.0,  7.0, 13.0,  5.0
	);
	return (m[idx] / 16.0) - 0.5;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 offset_dir = UV - vec2(0.5);
	float ca_t = pow(smoothstep(0.15, 1.0, prism_collapse), 1.35);
	float color_t = smoothstep(0.45, 1.0, prism_collapse);
	float purify_t = smoothstep(0.75, 1.0, prism_collapse);

	// Rare, brief temporal echo tremor in the frozen post-heat-death void
	float echo_cycle = mod(TIME, 4.5);
	float echo_pulse = exp(-pow((echo_cycle - 0.14) / 0.045, 2.0)) * purify_t;
	float row_shift = (hash12(vec2(floor(UV.y * 48.0), floor(TIME * 12.0))) - 0.5) * 0.005 * echo_pulse;
	vec2 base_uv = clamp(SCREEN_UV + vec2(row_shift, 0.0), vec2(0.001), vec2(0.999));

	vec2 uniform_ca_dir = vec2(0.935, 0.355);
	vec2 ca_offset = (offset_dir * chromatic_aberration + uniform_ca_dir * (ca_t * 0.0028)) * (1.0 + echo_pulse * 0.85);
	float r = texture(screen_tex, clamp(base_uv + ca_offset, vec2(0.001), vec2(0.999))).r;
	float g = texture(screen_tex, base_uv).g;
	float b = texture(screen_tex, clamp(base_uv - ca_offset, vec2(0.001), vec2(0.999))).b;
	vec3 col = vec3(r, g, b);
	if (motion_blur > 0.005) {
		vec2 blur_vec = (vec2(0.0, 0.024) + offset_dir * 0.016) * motion_blur;
		vec3 blur_acc = col;
		blur_acc += texture(screen_tex, clamp(base_uv - blur_vec * 0.35, vec2(0.001), vec2(0.999))).rgb;
		blur_acc += texture(screen_tex, clamp(base_uv - blur_vec * 0.70, vec2(0.001), vec2(0.999))).rgb;
		blur_acc += texture(screen_tex, clamp(base_uv + blur_vec * 0.35, vec2(0.001), vec2(0.999))).rgb;
		blur_acc += texture(screen_tex, clamp(base_uv + blur_vec * 0.70, vec2(0.001), vec2(0.999))).rgb;
		col = mix(col, blur_acc * 0.2, clamp(motion_blur * 0.85, 0.0, 0.85));
	}

	// Gritty contrast & distinct yellowish/dingy midtone grade (purifies completely at heat-death)
	col = clamp((col - 0.5) * contrast + 0.5, 0.0, 1.0);
	col *= mix(vec3(1.06, 1.00, 0.72), vec3(1.0), max(color_t * 0.9, purify_t));

	// 4x4 Bayer dithering + PS1-style color quantization (fades out into crystalline clarity at heat-death)
	vec2 low_res_coord = floor(FRAGCOORD.xy / dot_size);
	col += bayer4x4(low_res_coord) * dither_strength * (1.0 - purify_t);
	vec3 quantized = floor(clamp(col, 0.0, 1.0) * color_levels + 0.5) / color_levels;
	col = mix(quantized, clamp(col, 0.0, 1.0), purify_t);

	// Scanline & dot-matrix mask (softens in the purified post-heat-death space)
	vec2 local = fract(FRAGCOORD.xy / dot_size);
	float edge_x = smoothstep(0.0, 0.12, local.x) * (1.0 - smoothstep(0.88, 1.0, local.x));
	float edge_y = smoothstep(0.0, 0.24, local.y) * (1.0 - smoothstep(0.76, 1.0, local.y));
	float dot_mask = mix(mix(1.0 - grid_strength, 1.0, edge_x * edge_y), 1.0, purify_t * 0.75);

	vec3 sub = vec3(1.0);
	if (local.x < 0.333) {
		sub = vec3(1.0 + subpixel_tint, 1.0 - subpixel_tint * 0.5, 1.0 - subpixel_tint * 0.5);
	} else if (local.x < 0.666) {
		sub = vec3(1.0 - subpixel_tint * 0.5, 1.0 + subpixel_tint, 1.0 - subpixel_tint * 0.5);
	} else {
		sub = vec3(1.0 - subpixel_tint * 0.5, 1.0 - subpixel_tint * 0.5, 1.0 + subpixel_tint);
	}
	sub = mix(sub, vec3(1.0), purify_t * 0.85);

	// Subtle uneven screen grime (clears away at heat-death)
	float grime = mix(0.94 + 0.06 * sin(UV.x * 17.0 + UV.y * 11.0) * cos(UV.y * 23.0 - UV.x * 7.0), 1.0, purify_t);

	// Vignette: frames the center 3D monitor window when UI is shown, and expands to the full UI-less screen when UI is hidden
	vec2 vig_center = mix(vec2(0.5, 0.46), vec2(0.5, 0.5), ui_hidden_vignette);
	vec2 vig_scale = mix(vec2(2.35, 1.50), vec2(1.0, 1.0), ui_hidden_vignette);
	float dist = length((UV - vig_center) * vig_scale) * 1.4142;
	float eff_vig_strength = mix(vignette_strength, max(vignette_strength, 0.65), ui_hidden_vignette);
	float vig = 1.0 - smoothstep(0.24, 0.98, dist) * mix(eff_vig_strength, 0.12, purify_t);

	col = clamp((col * dot_mask * sub * grime) * vig, 0.0, 1.0);
	COLOR = vec4(col, 1.0);
}
