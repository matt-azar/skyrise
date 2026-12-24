shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_always;
// The Tiber from the water, at night, all of it worked out on a small globe round the camera:
// swells, the city on both banks, torches and lightning. It writes real depth, eight times
// nearer than life, so that things made of triangles can float in it.

#include "rome_weather.gdshaderinc"
#include "tiber_waves.gdshaderinc"

uniform vec2 point_at = vec2(0.0, -100.0); // Yonder point.
uniform vec4 wakes[8]; // x, z, age in seconds, size.
uniform float wet = 0.0; // Water running down the eyes.
uniform float bolt = 0.0;
uniform float shown = 1.0;

float noise2(vec2 p) {
	return value(p) * 0.6 + value(p * 2.3 + 5.0) * 0.4;
}

// A row of buildings on a bank. `u` runs along it and `v` up.
vec4 houses(float u, float v, float row, float haze) {
	float which = floor(u / 9.0);
	float a = hash(vec2(which, row));
	float x = fract(u / 9.0) * 2.0 - 1.0;
	float high = 4.5 + a * 7.0;
	float kind = hash(vec2(which, row + 4.0));
	if (kind > 0.72) { // A temple
		high = 6.0 + a * 2.0 + max(0.0, 0.9 - abs(x)) * 2.6;
	} else if (kind > 0.6) { // A dome
		high += sqrt(max(0.0, 0.62 - x * x)) * 4.5;
	} else if (abs(x + 0.3) < 0.09) { // Chimneys, though Rome had none
		high += 1.5;
	}
	if (v > high) {
		return vec4(0.0);
	}
	vec3 color = mix(vec3(0.018, 0.017, 0.022), vec3(0.05, 0.034, 0.024), smoothstep(7.0, 0.0, v));
	if (kind > 0.72 && v < 6.0 + a * 2.0) { // Columns, lit from between
		float post = smoothstep(0.25, 0.4, abs(fract(x * 3.0) - 0.5));
		color = mix(vec3(0.32, 0.14, 0.04) * (0.4 + 0.6 * smoothstep(7.0, 0.0, v)), color, post);
	} else {
		vec2 cell = vec2(floor(u / 1.5), floor(v / 2.1));
		vec2 in_cell = vec2(fract(u / 1.5), fract(v / 2.1));
		float lit = step(0.72, hash(cell + row * 13.0));
		float pane = step(abs(in_cell.x - 0.5), 0.2) * step(abs(in_cell.y - 0.5), 0.27);
		color += lit * pane * vec3(1.05, 0.48, 0.14) * (0.45 + 0.75 * hash(cell + 2.0)) * (0.9 + 0.1 * sin(clock * 6.0 + cell.x * 9.0));
	}
	color += vec3(0.30, 0.34, 0.44) * bolt * 0.5;
	return vec4(mix(color, vec3(0.05, 0.058, 0.08), haze), 1.0);
}

// The other city, far behind: towers, and nobody has turned the lights off.
vec4 towers(float u, float v) {
	float which = floor(u / 17.0);
	float a = hash(vec2(which, 77.0));
	float inset = abs(fract(u / 17.0) - 0.5);
	float high = 24.0 + a * a * 95.0;
	if (v > high || inset > 0.33 + 0.16 * hash(vec2(which, 5.0))) {
		return vec4(0.0);
	}
	vec2 cell = vec2(floor(u / 2.4), floor(v / 3.4));
	float lit = step(0.62, hash(cell + 31.0));
	float pane = step(abs(fract(u / 2.4) - 0.5), 0.3) * step(abs(fract(v / 3.4) - 0.5), 0.26);
	return vec4(vec3(0.030, 0.036, 0.052) + lit * pane * mix(vec3(0.42, 0.40, 0.32), vec3(0.28, 0.36, 0.46), hash(cell)) * 0.55, 1.0);
}

// The fire on yonder point: a flame above, a bowl and a post under it, and its glare.
vec4 beacon(vec3 from, vec3 way, vec3 light) {
	vec3 to = light - from;
	float far = dot(way, to);
	if (far < 0.0) {
		return vec4(0.0);
	}
	vec3 miss = from + way * far - light;
	float tall = miss.y + 0.5;
	float across = length(miss.xz);
	float lick = sin(clock * 9.0 + miss.y * 5.0) * 0.06 * max(tall, 0.0) + sin(clock * 5.3) * 0.05 * max(tall, 0.0);
	float wide = 0.42 * smoothstep(-0.10, 0.25, tall) * smoothstep(1.75 + 0.2 * sin(clock * 7.0), 0.2, tall);
	float flame = smoothstep(wide, wide * 0.25, abs(across + lick)) * step(0.02, wide);
	vec3 color = mix(vec3(0.95, 0.30, 0.05), vec3(2.2, 1.35, 0.55), flame * smoothstep(1.4, 0.0, tall)) * flame;
	float post = step(across, 0.45 - smoothstep(0.0, -0.3, tall) * 0.36) * step(tall, 0.05);
	float off = length(miss) / length(to);
	color += vec3(1.0, 0.55, 0.20) * 0.00035 / (off * off + 0.0012) * (0.88 + 0.12 * sin(clock * 11.0));
	return vec4(color, post);
}

// What a ray meets that never meets the water.
vec3 around(vec3 from, vec3 way) {
	float up = max(way.y, 0.035);
	vec3 color = sky(way.xz / up * 5.0 + from.xz * 0.02) * smoothstep(-0.02, 0.22, way.y) + vec3(0.045, 0.052, 0.075) * exp(-max(way.y, 0.0) * 9.0);
	color += vec3(0.5, 0.58, 0.8) * bolt * 0.35 * exp(-max(way.y, 0.0) * 1.5);
	float to_far = way.z < -0.0001 ? (point_at.y - 3.0 - from.z) / way.z : -1.0;
	float to_near = way.z > 0.0001 ? (9.0 - from.z) / way.z : -1.0;
	float t = max(to_far, to_near);
	if (t > 0.0 && t < 900.0) {
		vec3 at = from + way * t;
		float side = to_far > 0.0 ? 0.0 : 1.0;
		float t2 = t + 150.0 / max(abs(way.z), 0.001);
		vec4 behind = t2 < 1400.0 ? towers((from + way * t2).x + side * 400.0, from.y + way.y * t2) : vec4(0.0);
		color = mix(color, behind.rgb, behind.a * exp(-t2 * 0.0016));
		float haze = 1.0 - exp(-t * 0.006);
		vec4 back = houses(at.x * 0.8 + 131.0, (at.y - 1.0) * 0.72, 9.0 + side, min(haze + 0.35, 1.0));
		color = mix(color, back.rgb, back.a);
		vec4 row = houses(at.x + side * 57.0, at.y - 2.0, side, haze);
		color = mix(color, row.rgb, row.a);
		if (at.y < 2.0) { // The quay, and the light its torches throw on it
			float near = abs(fract(at.x / 13.0) - 0.5) * 13.0;
			color = mix(vec3(0.030, 0.027, 0.026) + vec3(0.34, 0.15, 0.045) * exp(-near * near * 0.13) * smoothstep(-0.5, 2.0, at.y), vec3(0.05, 0.058, 0.08), haze) + vec3(0.2) * bolt * 0.4;
		}
		vec2 torch = vec2((fract(at.x / 13.0) - 0.5) * 13.0, at.y - 3.0);
		color += vec3(1.0, 0.46, 0.13) * (0.10 / (dot(torch, torch) + 0.05)) * (0.8 + 0.2 * sin(clock * 9.0 + floor(at.x / 13.0) * 5.0)) * (1.0 - haze * 0.7);
	}
	float to_bridge = way.x < -0.0001 ? (-120.0 - from.x) / way.x : -1.0;
	if (to_bridge > 0.0) { // A bridge upstream
		vec3 at = from + way * to_bridge;
		if (at.z < 9.0 && at.z > point_at.y - 3.0 && at.y < 9.0) {
			float z = (fract(at.z / 18.0) - 0.5) * 18.0;
			if (at.y > 7.0 || length(vec2(z, max(at.y - 0.5, 0.0) * 1.25)) > 7.2) {
				color = vec3(0.026, 0.028, 0.038) + vec3(0.2) * bolt;
			}
			vec2 torch = vec2(z, at.y - 9.0);
			color += vec3(1.0, 0.46, 0.13) * 0.12 / (dot(torch, torch) + 0.12);
		}
	}
	vec4 fire = beacon(from, way, vec3(point_at.x, 4.2, point_at.y));
	color = mix(color, vec3(0.022, 0.016, 0.013), fire.a) + fire.rgb;
	return color;
}

void vertex() {
}

void fragment() {
	vec3 way = normalize((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD);
	// Drops running down the eyes bend what is behind them.
	if (wet > 0.01) {
		vec2 run = vec2(atan(way.x, -way.z) * 7.0, way.y * 5.0);
		float sheet = noise2(run * 0.7 + vec2(0.0, clock * 0.7)) - 0.5;
		run.y += clock * (0.6 + hash(vec2(floor(run.x), 1.0)));
		vec2 drop = fract(run) - 0.5;
		float here = step(1.0 - wet * 0.7, hash(floor(run))) * smoothstep(0.40, 0.1, length(drop));
		way = normalize(way + vec3(drop.x, drop.y, -drop.x) * here * 0.7 + vec3(0.0, sheet, 0.0) * wet * 0.22);
	}
	vec3 color;
	float far = 10.0;
	float over = eye.y - river(eye.xz);
	if (over < 0.0) { // Under the water
		vec3 bent = way + 0.12 * vec3(noise2(way.xy * 6.0 + clock * 0.7) - 0.5, noise2(way.yz * 6.0 - clock * 0.8) - 0.5, 0.0);
		float up = clamp(bent.y, 0.0, 1.0);
		float dark = exp(over * 0.8);
		color = mix(vec3(0.0015, 0.007, 0.008), vec3(0.012, 0.050, 0.052), smoothstep(-0.4, 1.0, bent.y)) * dark;
		float net = 1.0 - abs(noise2(bent.xz / max(up, 0.12) * 1.6 + clock * 0.5) * 2.0 - 1.0);
		color += vec3(0.05, 0.16, 0.16) * pow(net, 9.0) * up * dark * (0.6 + bolt * 6.0);
		vec3 to_light = normalize(vec3(point_at.x, 9.0, point_at.y) - eye);
		color += vec3(0.30, 0.13, 0.03) * pow(max(dot(bent, to_light), 0.0), 24.0) * dark;
		float mote = step(0.985, hash(floor(way.xy * 46.0 + vec2(0.0, clock * 1.5)))) * smoothstep(0.5, 0.0, length(fract(way.xy * 46.0 + vec2(0.0, clock * 1.5)) - 0.5));
		color += mote * vec3(0.06, 0.10, 0.09);
	} else {
		float t = 0.05;
		float before = 0.0;
		bool met = false;
		if (way.y < 0.32) {
			for (int i = 0; i < 44; i++) {
				vec3 p = eye + way * t;
				float gap = p.y - river(p.xz);
				if (gap < 0.004 * t) {
					met = true;
					break;
				}
				if (p.y > 2.9 && way.y > 0.0) {
					break;
				}
				before = t;
				t += max(gap * 0.62, 0.03 + t * 0.022);
				if (t > 160.0) {
					break;
				}
			}
			if (!met && way.y < -0.004) {
				t = min((0.35 - eye.y) / way.y, 400.0);
				met = t > 0.0;
				before = t;
			}
		}
		// Neither bank is water.
		if (met && (eye.z + way.z * t < point_at.y - 2.0 || eye.z + way.z * t > 9.0)) {
			met = false;
		}
		if (met) {
			for (int i = 0; i < 4; i++) {
				float half_way = (before + t) * 0.5;
				vec3 p = eye + way * half_way;
				if (p.y < river(p.xz)) {
					t = half_way;
				} else {
					before = half_way;
				}
			}
			vec3 p = eye + way * t;
			float e = 0.03 + t * 0.006;
			float here = river(p.xz);
			vec2 slope = vec2(river(p.xz + vec2(e, 0.0)) - here, river(p.xz + vec2(0.0, e)) - here) / e;
			float fine = 1.0 / (1.0 + t * 0.10);
			vec2 q = p.xz * 2.6 + clock * vec2(0.5, 0.35);
			slope += (vec2(noise2(q + vec2(0.12, 0.0)) - noise2(q), noise2(q + vec2(0.0, 0.12)) - noise2(q)) * 2.6
					+ vec2(noise2(q * 3.7 + vec2(0.2, 0.0)) - noise2(q * 3.7), noise2(q * 3.7 + vec2(0.0, 0.2)) - noise2(q * 3.7)) * 0.9 * fine) * (0.35 + 0.65 * fine);
			float foam = smoothstep(0.86, 1.25, here + noise2(p.xz * 1.7) * 0.5) * 0.5 + smoothstep(0.35, 1.0, breaking(p.xz)) * 0.9;
			for (int i = 0; i < 8; i++) {
				vec2 off = p.xz - wakes[i].xy;
				float age = wakes[i].z;
				float ring = length(off);
				float wide = 0.18 + age * 0.55;
				float left = wakes[i].w * exp(-age * 0.9);
				foam += left * smoothstep(wide * 1.15, wide * 0.3, ring) * 1.1;
				slope += normalize(off + 0.0001) * sin((ring - wide) * 13.0) * exp(-abs(ring - wide) * 4.0) * left * 0.55;
			}
			float lace = noise2(p.xz * vec2(3.0, 5.5) + clock * 0.15 + slope * 0.4) * 0.65 + noise2(p.xz * vec2(11.0, 17.0) - clock * 0.3) * 0.5;
			foam = clamp(foam, 0.0, 1.0) * smoothstep(0.50, 0.98, lace + min(foam, 1.0) * 0.16) * (0.55 + 0.45 * smoothstep(0.4, 0.9, noise2(p.xz * 1.3)));
			vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
			vec3 back = reflect(way, up);
			back.y = abs(back.y) + 0.01;
			float glance = 0.03 + 0.97 * pow(1.0 - clamp(dot(-way, up), 0.0, 1.0), 4.0);
			vec3 deep = vec3(0.0045, 0.014, 0.017) + vec3(0.010, 0.045, 0.043) * smoothstep(0.3, 1.5, here) * (1.0 - max(up.y - 0.6, 0.0));
			deep += vec3(0.10, 0.17, 0.19) * bolt * (0.4 + smoothstep(0.2, 1.4, here));
			color = mix(deep, around(p, back), min(glance, 0.9));
			vec3 to_light = vec3(point_at.x, 4.2, point_at.y) - p;
			float shine = pow(max(dot(back, normalize(to_light)), 0.0), 90.0);
			color += vec3(1.0, 0.50, 0.17) * shine * 0.9;
			color = mix(color, vec3(0.115, 0.135, 0.16) + vec3(0.16, 0.08, 0.03) * exp(-length(to_light) * 0.05) + vec3(0.5, 0.58, 0.7) * bolt, foam);
			color = mix(color, vec3(0.045, 0.052, 0.072), 1.0 - exp(-t * 0.0065));
			far = min(t, 10.0);
		} else {
			color = around(eye, way);
		}
	}
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + way * far * SMALL, 1.0);
	DEPTH = clip.z / clip.w;
	ALBEDO = color;
	ALPHA = shown;
}
