// What the telescope sees, for the eyepiece and for the plates taken with it. Everything is
// drawn here instead of the scene. Places are given from the middle of the view, in half views.

uniform sampler2D earth_day : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D city_lights : filter_linear_mipmap, repeat_enable;
uniform sampler2D coast : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D towers : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D window : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D chairs : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D jupiter : source_color, filter_linear_mipmap, repeat_enable;

uniform float half_view = 2.6; // Degrees from the middle to the edge.
uniform vec2 aim; // Compass degrees and degrees up.
uniform vec2 earth_from;
uniform vec3 sun = vec3(0.92, 0.2, 0.3); // As the Earth is seen: right, up, toward us.
uniform float earth_middle = 0.461; // The longitude in the middle, as part of its map.
uniform vec2 city_from;
uniform vec2 jupiter_from;
uniform vec2 saturn_from;
uniform vec2 pleiades_from;
uniform vec2 hill_from; // Where the chairs stand.
uniform float lamp = 1.0; // The window.
uniform float turned = 0.0; // One chair looks this way.
uniform float day = 1.0;

const float EARTH = 1.0; // Radii in degrees.
const float JUPITER = 0.035;
const float SATURN = 0.024;
const float COAST = 0.0094; // Half the width of each picture of the city, in degrees.
const float TOWERS = 0.00016;
const float WINDOW = 0.00000196;
const vec2 LIT = vec2(0.5039, 0.3906); // The window's place in the picture of the towers.

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float grain(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash21(floor(i + vec2(0, 1) + 0.5)), hash21(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

float rough(vec2 p) {
	return grain(p) * 0.5 + grain(p * 2.1 + 7.0) * 0.27 + grain(p * 4.3 + 3.0) * 0.15 + grain(p * 8.9) * 0.08;
}

vec3 star(vec2 p, vec2 at, float bright, vec3 color) {
	float r = length(p - at);
	return color * bright * (exp(-r * r * 9000.0) + 0.018 * bright / (1.0 + r * r * 5000.0));
}

vec3 stars(vec2 p) {
	vec3 sum = vec3(0.0);
	vec2 flat_aim = aim * vec2(cos(radians(aim.y)), 1.0);
	float level = floor(log2(half_view));
	for (int i = 0; i < 3; i++) { // Closer in, fainter ones come out.
		float cell = exp2(level - 1.0 + float(i));
		vec2 at = (flat_aim + p * half_view) / cell;
		vec2 id = floor(at);
		float luck = hash21(id + cell * 17.0);
		if (luck < 0.34) {
			vec2 off = vec2(hash21(id + 3.1), hash21(id + 9.7)) * 0.8 + 0.1;
			float r = length(at - id - off) * cell / half_view;
			float shine = pow(hash21(id + 5.3), 3.0) * 1.5 + 0.12;
			shine *= i == 0 ? smoothstep(exp2(level + 1.0), exp2(level), half_view) : 1.0;
			vec3 tint = mix(vec3(1.0, 0.82, 0.66), vec3(0.72, 0.84, 1.0), hash21(id + 1.7));
			sum += tint * shine * exp(-r * r * 26000.0);
		}
	}
	return sum;
}

vec3 globe(vec2 p, inout float cover) {
	vec2 q = (p - earth_from) * half_view / EARTH;
	float r = length(q);
	vec3 toward = normalize(sun);
	if (r > 1.0) {
		float lit = smoothstep(-0.3, 0.4, dot(vec3(q / r, 0.0), toward));
		return vec3(0.12, 0.28, 0.6) * exp(-(r - 1.0) * 60.0) * lit;
	}
	cover = 1.0;
	vec3 ball = vec3(q, sqrt(max(1.0 - r * r, 0.0)));
	vec2 uv = vec2(atan(ball.x, ball.z) / TAU + earth_middle, acos(clamp(ball.y, -1.0, 1.0)) / PI);
	vec3 land = textureLod(earth_day, uv, 0.0).rgb;
	float light = dot(ball, toward);
	float sunny = smoothstep(-0.05, 0.28, light);
	float night = smoothstep(0.02, -0.16, light);
	vec3 color = land * sunny * 1.35 + vec3(0.16, 0.36, 0.8) * pow(1.0 - ball.z, 3.0) * sunny * 0.8;
	color += land * vec3(0.05, 0.07, 0.12) * night * 0.7;
	float far = smoothstep(0.004, 0.03, half_view);
	float lights = textureLod(city_lights, uv, 0.0).r;
	color += vec3(1.0, 0.72, 0.38) * lights * lights * 1.7 * night * far;
	return color;
}

vec3 city(vec2 p, vec3 under) {
	under *= mix(0.12, 1.0, smoothstep(0.012, 0.14, half_view)); // The maps are too coarse from here on, so they fade.
	vec2 d = (p - city_from) * half_view;
	if (half_view > 0.35 || length(d) > COAST * 1.5) {
		return under;
	}
	vec2 a = d / COAST;
	float near = smoothstep(0.3, 0.05, half_view) * smoothstep(1.0, 0.55, length(a));
	vec3 color = mix(under, texture(coast, a * vec2(0.5, -0.5) + 0.5).rgb * 1.15 * mix(0.06, 1.0, smoothstep(0.00025, 0.0016, half_view)), near);
	vec2 t = d / TOWERS;
	vec2 at = LIT + t * vec2(0.5, -0.5);
	float closer = smoothstep(0.0012, 0.00022, half_view) * smoothstep(1.5, 0.75, max(abs(t.x), abs(t.y) * 0.8));
	if (closer > 0.0) {
		vec3 seen = textureLod(towers, clamp(at, 0.001, 0.999), max(log2(half_view / TOWERS), 0.0)).rgb * 2.1;
		vec2 off = abs(at - LIT) * 1024.0;
		float pane = (1.0 - smoothstep(1.6, 2.4, off.x)) * (1.0 - smoothstep(3.2, 4.4, off.y));
		float halo = exp(-dot(off, off) * 0.006) * 0.35;
		seen = mix(seen, vec3(1.0, 0.92, 0.68), pane * lamp) + vec3(1.0, 0.8, 0.5) * halo * lamp;
		color = mix(color, seen, closer);
	}
	vec2 w = d / WINDOW;
	float closest = smoothstep(0.00002, 0.000006, half_view) * smoothstep(1.3, 0.9, max(abs(w.x), abs(w.y)));
	if (closest > 0.0) {
		vec3 inside = textureLod(window, clamp(vec2(0.5, 0.508) + w * vec2(0.5, -0.5), 0.0, 1.0), 0.0).rgb;
		float room = step(abs(w.x), 0.3165) * step(abs(w.y), 0.6446); // The glass, without its frame.
		inside *= mix(1.0, mix(0.045, 1.0, lamp), room);
		inside += vec3(0.02, 0.03, 0.05) * room * (1.0 - lamp);
		color = mix(color, inside, closest);
	}
	return color;
}

vec3 planets(vec2 p, vec3 under) {
	vec3 color = under;
	vec2 j = (p - jupiter_from) * half_view / JUPITER;
	float r = length(j);
	if (r < 1.0) {
		vec3 ball = vec3(j, sqrt(1.0 - r * r));
		color = textureLod(jupiter, vec2(atan(ball.x, ball.z) / TAU + 0.3 + TIME * 0.0006, acos(ball.y) / PI), 0.0).rgb * (0.25 + 0.95 * ball.z) * smoothstep(1.0, 0.95, r);
	} else if (r < 30.0) {
		vec2 at = jupiter_from;
		float unit = JUPITER / half_view;
		color += star(p, at + vec2(-3.4, 0.10) * unit, 0.8, vec3(1.0, 0.93, 0.75)) + star(p, at + vec2(4.9, -0.12) * unit, 0.8, vec3(0.95, 0.95, 1.0));
		color += star(p, at + vec2(8.7, 0.22) * unit, 1.0, vec3(0.95, 0.93, 0.88)) + star(p, at + vec2(-10.4, -0.3) * unit, 0.7, vec3(0.85, 0.88, 0.95));
	}
	vec2 s = (p - saturn_from) * half_view / SATURN;
	s = mat2(vec2(0.94, -0.34), vec2(0.34, 0.94)) * s;
	if (length(s) < 3.0) {
		float globe_r = length(s * vec2(1.0, 1.08));
		vec2 plane = vec2(s.x, s.y / 0.32);
		float ring_r = length(plane);
		float ring = smoothstep(1.28, 1.34, ring_r) * (1.0 - smoothstep(2.24, 2.3, ring_r)) * (1.0 - 0.85 * smoothstep(0.035, 0.0, abs(ring_r - 1.98)));
		ring *= 0.55 + 0.35 * sin(ring_r * 21.0) * 0.3 + 0.25 * smoothstep(1.4, 1.8, ring_r);
		vec3 rings = vec3(0.92, 0.82, 0.62) * ring;
		if (globe_r < 1.0) {
			float z = sqrt(1.0 - globe_r * globe_r);
			vec3 body = mix(vec3(0.86, 0.72, 0.46), vec3(0.96, 0.86, 0.62), 0.5 + 0.5 * sin(s.y * 11.0 + 0.6)) * (0.2 + 0.9 * z);
			body *= 1.0 - 0.5 * smoothstep(0.1, 0.0, abs(plane.y / 3.0 + 0.24 - 0.1 * s.x * s.x));
			color = s.y < 0.0 ? mix(body, rings, step(0.03, ring) * 0.95) : body;
		} else {
			color += rings;
		}
	}
	return color;
}

vec3 sisters(vec2 p) {
	vec2 at = p - pleiades_from;
	if (length(at) * half_view > 2.2) {
		return vec3(0.0);
	}
	float unit = 1.0 / half_view;
	vec3 blue = vec3(0.68, 0.82, 1.0), sum = vec3(0.0);
	vec4 list[9] = {vec4(0.0, 0.0, 1.6, 0), vec4(-0.39, 0.05, 1.2, 0), vec4(0.40, 0.05, 1.2, 0), vec4(0.30, 0.31, 1.05, 0), vec4(0.23, -0.20, 1.0, 0), vec4(0.47, 0.25, 0.85, 0), vec4(-0.40, 0.15, 0.6, 0), vec4(0.36, 0.43, 0.5, 0), vec4(0.55, 0.12, 0.45, 0)};
	for (int i = 0; i < 9; i++) {
		sum += star(at, list[i].xy * unit, list[i].z, blue);
		vec2 d = at * half_view - list[i].xy;
		sum += blue * vec3(0.5, 0.75, 1.0) * 0.05 * list[i].z * exp(-dot(d, d) * 60.0) * (0.35 + rough(d * 14.0 + float(i)));
	}
	return sum;
}

vec3 hills(vec2 p, vec3 under) {
	float across = aim.x + p.x * half_view / cos(radians(aim.y));
	float up = aim.y + p.y * half_view;
	float from_top = across - 171.3;
	float crest = 0.7 + rough(vec2(across * 0.16, 2.0)) * 1.9 + rough(vec2(across * 1.3, 5.0)) * 0.22;
	float hill = 4.55 - from_top * from_top * 0.016 + (rough(vec2(across * 0.9, 1.0)) - 0.5) * 0.12;
	crest = max(crest, hill);
	vec3 color = under;
	if (up < crest) {
		vec2 g = vec2(across, up * 2.6);
		float slope = rough(g * 1.7) - rough(g * 1.7 + vec2(0.16, 0.05));
		float pits = rough(g * 7.0) - rough(g * 7.0 + vec2(0.18, 0.06));
		float shade = clamp(0.40 + slope * 1.5 + pits * 0.75, 0.02, 1.0);
		color = vec3(0.60, 0.585, 0.56) * shade * mix(0.05, 1.0, day);
	}
	vec2 c = (p - hill_from) * half_view / vec2(4.1, 1.025) + vec2(0.5, 0.12);
	if (all(greaterThan(c, vec2(0.0))) && all(lessThan(c, vec2(1.0)))) {
		vec4 seat = textureLod(chairs, vec2(c.x, (1.0 - c.y + (turned > 0.5 ? 1.0 : 0.0)) * 0.5), max(log2(half_view * 0.55), 0.0));
		color = mix(color, seat.rgb * mix(0.10, 0.95, day), seat.a);
	}
	return color;
}

vec3 sky_at(vec2 p) {
	float cover = 0.0;
	vec3 earth = globe(p, cover);
	vec3 color = earth;
	if (cover > 0.0) {
		color = city(p, earth);
	} else {
		color += stars(p) + sisters(p);
		color = planets(p, color);
	}
	return hills(p, color);
}
