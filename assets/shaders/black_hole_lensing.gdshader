shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec3 bh_center = vec3(0.0, 0.0, 0.0);
uniform float bh_scale = 1.0;
uniform float evap_progress = 0.0;
uniform float spin_time = 0.0;
uniform float intensity = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec2 disk_bounds() {
	float r_in = mix(0.42, 0.24, evap_progress);
	float r_out = mix(2.45, 1.55, evap_progress * evap_progress);
	return vec2(r_in, r_out);
}

float disk_height(float hr, float r_in, float r_out) {
	float t = clamp((hr - r_in) / max(r_out - r_in, 0.001), 0.0, 1.0);
	return pow(1.0 - t, 2.2) * mix(0.12, 0.07, evap_progress);
}

float sample_clouds(vec2 xz, float rot_a, float rot_b) {
	float ca = cos(rot_a);
	float sa = sin(rot_a);
	vec2 xz1 = vec2(xz.x * ca - xz.y * sa, xz.x * sa + xz.y * ca);

	float cb = cos(rot_b);
	float sb = sin(rot_b);
	vec2 xz2 = vec2(xz.x * cb - xz.y * sb, xz.x * sb + xz.y * cb);

	float clouds1 = noise2(xz1 * 1.5 + vec2(3.1, 7.4));
	float clouds2 = noise2(xz2 * 3.0 + vec2(11.3, 2.9));
	return smoothstep(0.22, 0.80, clouds1 * 0.65 + clouds2 * 0.35);
}

vec3 disk_sample_channel(vec2 xz, vec2 bounds) {
	float hr = length(xz);
	float r_in = bounds.x;
	float r_out = bounds.y;
	float t = (hr - r_in) / (r_out - r_in);
	if (t < 0.0 || t > 0.96) {
		return vec3(0.0);
	}
	float edge_fade = smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.58, 0.88, t));

	// Differential Keplerian-like rotation: inner orbits faster than outer, using dual-phase advection to avoid infinite wind-up
	float omega = mix(2.4, 0.35, pow(clamp(t, 0.0, 1.0), 0.70)) * (1.0 + evap_progress * 1.2);
	float cycle_rate = 0.10;
	float cycle_span = 1.0 / cycle_rate;
	float p0 = fract(spin_time * cycle_rate);
	float p1 = fract(spin_time * cycle_rate + 0.5);
	float w0 = 1.0 - abs(p0 * 2.0 - 1.0);
	float w1 = 1.0 - w0;
	float a0 = (p0 - 0.5) * cycle_span * omega;
	float a1 = (p1 - 0.5) * cycle_span * omega;
	float clump = sample_clouds(xz, a0, a0 * 1.6) * w0 + sample_clouds(xz, a1, a1 * 1.6) * w1;

	// Irregular non-uniform circular bands (1D radial noise so rings vary in width & spacing)
	float radial_n1 = noise2(vec2(hr * 4.8, 1.7));
	float radial_n2 = noise2(vec2(hr * 11.5, 8.3));
	float circular_bands = mix(0.42, 1.15, smoothstep(0.22, 0.78, radial_n1 * 0.65 + radial_n2 * 0.35));
	float density = edge_fade * circular_bands * mix(0.40, 1.45, clump);

	// Subtle relativistic Doppler beaming (left side slightly brighter/cooler)
	float doppler = clamp(1.0 - 0.28 * (xz.x / max(hr, 0.01)), 0.65, 1.35);
	// Completely opaque black ring at the outermost perimeter, with rotating wispy gaps matching the disk texture
	float black_pattern = smoothstep(0.22, 0.44, clump * circular_bands);
	float outer_black_ring = smoothstep(0.65, 0.72, t) * (1.0 - smoothstep(0.94, 0.96, t)) * black_pattern;
	// High optical opacity across the disk body so foreground disk occludes background arches & shadow
	float disk_opacity = clamp(max(edge_fade * 1.15, outer_black_ring), 0.0, 1.0);
	return vec3(density * doppler, disk_opacity, t);
}

vec4 sample_disk(vec3 hit_p, vec3 ray_dir) {
	// Disk inner/outer bounds shift non-uniformly as the black hole evaporates
	vec2 bounds = disk_bounds();
	float ca_strength = pow(smoothstep(0.15, 1.0, evap_progress), 1.45);

	vec3 ch_g = disk_sample_channel(hit_p.xz, bounds);
	vec3 ch_r = ch_g;
	vec3 ch_b = ch_g;

	if (ca_strength > 0.005) {
		vec2 radial = normalize(hit_p.xz + vec2(0.0001));
		vec2 ca_vec = radial + vec2(-radial.y, radial.x) * 0.45;
		float ca_offset = ca_strength * 0.28;
		// Reuse green density modulated by shifted radial fade for fast CA fringes without 3x full noise evaluation
		vec2 bounds_r = bounds;
		float r_r = length(hit_p.xz + ca_vec * ca_offset);
		float r_b = length(hit_p.xz - ca_vec * ca_offset);
		float t_r = clamp((r_r - bounds_r.x) / (bounds_r.y - bounds_r.x), 0.0, 1.0);
		float t_b = clamp((r_b - bounds_r.x) / (bounds_r.y - bounds_r.x), 0.0, 1.0);
		float fade_g = max(smoothstep(0.0, 0.07, ch_g.z) * (1.0 - smoothstep(0.58, 0.88, ch_g.z)), 0.01);
		float fade_r = smoothstep(0.0, 0.07, t_r) * (1.0 - smoothstep(0.58, 0.88, t_r));
		float fade_b = smoothstep(0.0, 0.07, t_b) * (1.0 - smoothstep(0.58, 0.88, t_b));
		ch_r.x = ch_g.x * (fade_r / fade_g);
		ch_b.x = ch_g.x * (fade_b / fade_g);
	}

	float t = ch_g.z;
	// Shift palette hotter/bluer as Hawking temperature rises during evaporation
	vec3 inner_white = mix(vec3(1.00, 0.94, 0.96), vec3(0.84, 0.94, 1.00), evap_progress);
	vec3 mid_lavender = mix(vec3(0.76, 0.74, 0.88), vec3(0.58, 0.76, 1.00), evap_progress);
	vec3 outer_peach = mix(vec3(0.74, 0.54, 0.46), vec3(0.70, 0.50, 0.82), evap_progress);

	vec3 base_col = mix(inner_white, mid_lavender, smoothstep(0.0, 0.45, t));
	base_col = mix(base_col, outer_peach, smoothstep(0.35, 0.90, t));

	vec3 rgb_density = vec3(ch_r.x, ch_g.x, ch_b.x);
	float disk_opacity = max(ch_r.y, max(ch_g.y, ch_b.y));
	return vec4(base_col * rgb_density * 2.2, disk_opacity);
}

vec3 tilt_vec(vec3 v) {
	// Subtle dynamic precession wobble as mass evaporates
	float wobble = sin(spin_time * 0.55) * (0.04 * evap_progress);
	float cx = cos(-0.175 + wobble);
	float sx = sin(-0.175 + wobble);
	vec3 vx = vec3(v.x, v.y * cx - v.z * sx, v.y * sx + v.z * cx);
	float cz = cos(-0.06 + cos(spin_time * 0.4) * 0.05 * evap_progress);
	float sz = sin(-0.06 + cos(spin_time * 0.4) * 0.05 * evap_progress);
	return vec3(vx.x * cz - vx.y * sz, vx.x * sz + vx.y * cz, vx.z);
}

void fragment() {
	vec3 world_pos = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = max(bh_scale, 0.001);
	vec3 pos = tilt_vec((CAMERA_POSITION_WORLD - bh_center) / s);
	vec3 dir = normalize(tilt_vec(world_pos - CAMERA_POSITION_WORLD));

	float ca_strength = pow(smoothstep(0.15, 1.0, evap_progress), 1.45);
	if (ca_strength > 0.001) {
		// Spacetime collapse: progressive shear ripple & horizontal slice tearing
		float tear_wave = sin(dir.y * 22.0 + spin_time * 3.2) * cos(dir.x * 18.0 - spin_time * 2.4);
		float slice_tear = (hash21(vec2(floor(dir.y * 26.0), floor(spin_time * 5.0))) - 0.5) * 2.0;
		dir = normalize(dir + vec3(
			tear_wave * 0.07 * ca_strength + slice_tear * 0.04 * pow(ca_strength, 1.6),
			sin(dir.x * 16.0 - spin_time * 2.6) * 0.045 * ca_strength,
			0.0
		));
	}

	// Advance ray onto bounding sphere r = 3.6 so small bh_scale never clips the disk
	float bound_r = 3.6;
	float b_dot = dot(pos, dir);
	float c_val = dot(pos, pos) - bound_r * bound_r;
	if (c_val > 0.0) {
		float disc = b_dot * b_dot - c_val;
		if (disc < 0.0) {
			discard;
		}
		float t_enter = -b_dot - sqrt(disc);
		if (t_enter > 0.0) {
			pos += dir * t_enter;
		}
	}

	// Event horizon shrinks non-uniformly relative to the disk & slowly shimmers
	float horizon_shimmer = sin(atan(pos.y, pos.x) * 4.0 + spin_time * 1.1) * 0.006;
	float rs = mix(0.28, 0.09, evap_progress) + horizon_shimmer;
	float grav_strength = mix(0.95, 0.55, evap_progress);
	vec3 accum = vec3(0.0);
	float transmittance = 1.0;
	bool hit_horizon = false;
	float min_r = 100.0;
	vec2 bounds = disk_bounds();

	// Raymarch curved geodesic around the Schwarzschild black hole
	for (int i = 0; i < 44; i++) {
		float r2 = dot(pos, pos);
		float r = sqrt(r2);
		min_r = min(min_r, r);

		if (r < rs) {
			hit_horizon = true;
			break;
		}
		if (r > 7.5 && dot(pos, dir) > 0.0) {
			break;
		}

		float step_len = clamp(r * 0.14, 0.03, 0.24);
		vec3 grav = -pos * (grav_strength * rs / max(r2 * r, 0.015));
		vec3 next_dir = normalize(dir + grav * step_len);
		vec3 next_pos = pos + next_dir * step_len;

		// Check curved disk surface (y = +/- disk_height(r)) crossing with front-to-back occlusion
		float h0 = disk_height(length(pos.xz), bounds.x, bounds.y);
		float h1 = disk_height(length(next_pos.xz), bounds.x, bounds.y);
		float top0 = pos.y - h0;
		float top1 = next_pos.y - h1;
		float bot0 = pos.y + h0;
		float bot1 = next_pos.y + h1;

		bool crossed = false;
		float frac = 0.0;
		if ((top0 > 0.0 && top1 <= 0.0) || (top0 < 0.0 && top1 >= 0.0)) {
			crossed = true;
			frac = abs(top0) / max(abs(top0 - top1), 0.0001);
		} else if ((h0 > 0.005 || h1 > 0.005) && ((bot0 > 0.0 && bot1 <= 0.0) || (bot0 < 0.0 && bot1 >= 0.0))) {
			crossed = true;
			frac = abs(bot0) / max(abs(bot0 - bot1), 0.0001);
		}

		if (crossed) {
			vec3 hit_p = mix(pos, next_pos, frac);
			vec4 d_sample = sample_disk(hit_p, next_dir);
			if (d_sample.a > 0.001) {
				accum += d_sample.rgb * d_sample.a * transmittance;
				transmittance *= (1.0 - d_sample.a);
				if (transmittance < 0.02) {
					break;
				}
			}
		}

		pos = next_pos;
		dir = next_dir;
	}

	// Dynamic swirling photon ring around the black shadow with progressive RGB chromatic split
	float rim_angle = atan(pos.y, pos.x);
	float rim_ripple = 0.65 + 0.35 * sin(rim_angle * 3.0 + spin_time * 1.0) * cos(rim_angle * 5.0 - spin_time * 1.3);
	float pr_split = ca_strength * 0.065;
	float pr_r = exp(-pow((min_r - (rs * 1.24 - pr_split)) * 36.0, 2.0));
	float pr_g = exp(-pow((min_r - rs * 1.24) * 36.0, 2.0));
	float pr_b = exp(-pow((min_r - (rs * 1.24 + pr_split)) * 36.0, 2.0));
	vec3 photon_ring_rgb = vec3(pr_r, pr_g, pr_b) * (0.55 + 0.55 * rim_ripple);
	vec3 photon_col = vec3(0.76, 0.82, 1.0) * photon_ring_rgb * transmittance;

	vec3 final_col = (accum + photon_col) * intensity;
	float disk_alpha = clamp(max(1.0 - transmittance, max(final_col.r, max(final_col.g, final_col.b)) * 1.15), 0.0, 1.0);
	float alpha = hit_horizon ? 1.0 : disk_alpha;

	if (alpha < 0.01) {
		discard;
	}

	ALBEDO = final_col;
	ALPHA = alpha;
}
