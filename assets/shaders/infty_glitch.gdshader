shader_type canvas_item;

uniform float glitch_amount : hint_range(0.0, 1.0) = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec4 base_col = COLOR;
	if (glitch_amount <= 0.001) {
		COLOR = texture(TEXTURE, UV) * base_col;
	} else {
		float burst = step(0.76, fract(sin(floor(TIME * 8.0) * 73.13) * 43758.5453)) * glitch_amount;
		float band = floor(UV.y * 10.0);
		float band_rand = hash12(vec2(band, floor(TIME * 24.0)));
		float tear = step(0.58, band_rand) * (hash12(vec2(band + 3.1, floor(TIME * 31.0))) - 0.5) * 0.022 * (0.25 + burst * 1.45);
		float jitter = (hash12(vec2(floor(UV.y * 28.0), floor(TIME * 19.0))) - 0.5) * 0.003 * glitch_amount;

		vec2 shifted_uv = UV + vec2(tear + jitter, 0.0);
		float ca_shift = (0.0018 + 0.0055 * burst) * glitch_amount;

		vec4 tex_r = texture(TEXTURE, shifted_uv + vec2(ca_shift, 0.0));
		vec4 tex_g = texture(TEXTURE, shifted_uv);
		vec4 tex_b = texture(TEXTURE, shifted_uv - vec2(ca_shift, 0.0));

		float alpha = max(max(tex_r.a, tex_g.a), tex_b.a);
		float scan_drop = 1.0 - step(0.92, hash12(vec2(floor(UV.y * 18.0), floor(TIME * 27.0)))) * 0.45 * burst;
		COLOR = vec4(tex_r.r * base_col.r, tex_g.g * base_col.g, tex_b.b * base_col.b, alpha * base_col.a * scan_drop);
	}
}
