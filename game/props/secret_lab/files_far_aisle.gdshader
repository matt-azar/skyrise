shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The aisle behind the gate, which goes on. Its racks, crates and lamps are worked out
// for each ray, so there is nothing back there at all.

uniform float lit = 99.0; // Lamps nearer than this are on, in meters.
uniform float low = 0.0;
varying vec3 eye;
varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 23758.5453);
}

void vertex() {
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 way = normalize(at - eye);
	way.z = min(way.z, -0.001);
	float side = sign(way.x) * 1.15;
	float to_side = (side - at.x) / way.x;
	float to_floor = way.y < 0.0 ? (low - at.y) / way.y : (low + 3.7 - at.y) / way.y;
	float far = min(to_side, to_floor);
	vec3 hit = at + way * far;
	float deep = -hit.z;
	float shade = 1.0;
	vec3 color;
	if (to_side < to_floor) {
		float y = hit.y - low;
		float shelf = fract(y / 1.05);
		vec2 cell = vec2(floor(deep / 0.86), floor(y / 1.05) + side * 9.0);
		vec2 in_cell = vec2(fract(deep / 0.86), shelf);
		float wide = 0.72 + 0.2 * hash(cell + 3.0);
		float high = 0.45 + 0.4 * hash(cell);
		float back = 0.0;
		if (in_cell.x < wide && in_cell.y < high && hash(cell + 7.0) > 0.06) {
			color = mix(vec3(0.56, 0.42, 0.25), vec3(0.42, 0.3, 0.17), hash(floor(cell + 1.0 + 0.5)));
			vec2 rim = min(in_cell, vec2(wide, high) - in_cell);
			color *= 0.82 + 0.3 * step(0.07, min(rim.x * 0.86, rim.y * 1.05));
			color *= 0.9 + 0.1 * step(0.06, fract(in_cell.y * 7.0));
			vec2 mark = (in_cell - vec2(wide * 0.5, high * 0.62)) * vec2(1.0, 1.3);
			color *= 1.0 - 0.65 * step(abs(mark.x), 0.17) * step(abs(mark.y), 0.045) * step(0.35, fract(deep * 13.0 + hash(cell)));
		} else {
			color = vec3(0.05, 0.045, 0.04);
		}
		color = mix(color, vec3(0.36, 0.34, 0.27), step(0.93, shelf));
		color = mix(color, vec3(0.42, 0.39, 0.31), step(abs(fract(deep / 2.58) - 0.02), 0.018));
	} else if (way.y < 0.0) {
		color = vec3(0.30, 0.29, 0.26) * (0.94 + 0.06 * step(0.02, fract(deep / 1.4)));
		color = mix(color, vec3(0.66, 0.5, 0.12), step(abs(abs(hit.x) - 0.92), 0.03) * 0.7);
	} else {
		color = vec3(0.14, 0.135, 0.125);
	}
	float each = 3.2;
	float lamp = (floor(deep / each) + 0.5) * each;
	float glow = 0.0;
	for (int i = -1; i <= 1; i++) {
		float there = lamp + float(i) * each;
		if (there > 0.0 && there < lit) {
			glow += 1.15 / (1.0 + 0.55 * pow(length(vec3(hit.x, hit.y - low - 3.3, deep - there)), 2.0));
		}
	}
	color *= 0.012 + glow * exp(-deep * 0.018) + 0.35 * exp(-deep * 1.1);
	if (to_side >= to_floor && way.y > 0.0 && lamp < lit) {
		color += vec3(1.0, 0.93, 0.76) * step(abs(hit.x), 0.13) * step(abs(deep - lamp), 0.62) * 1.5;
	}
	ALBEDO = mix(vec3(0.012, 0.011, 0.01), color, exp(-deep * 0.022));
}
