shader_type spatial;
render_mode unshaded, fog_disabled;
// Night over the drive-in, on its ceiling and its walls. It is drawn by direction and
// not by place, so it seems to be miles away. Below the horizon it shows dark fields.

uniform vec3 satellite = vec3(0.0, -1.0, 0.0); // Which way it is. Moved by DinerMoonwatch.
uniform float satellite_light = 0.0;
uniform float starlight = 1.0; // 0 with the stars switched off, more than 1 when they come out. Faded by DinerMoonwatch.

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 57.3);
}

float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

// Stars sit in cells on the faces of a cube, one in a few of them.
float stars(vec3 way, float cells, float few) {
	vec3 a = abs(way);
	vec2 at = a.y > a.x && a.y > a.z ? way.xz / a.y + 10.0 : a.x > a.z ? way.yz / a.x + 20.0 * sign(way.x) + 50.0 : way.xy / a.z + 30.0 * sign(way.z) + 100.0;
	vec2 cell = floor(at * cells);
	vec2 inside = fract(at * cells) - 0.5;
	float lucky = hash(cell);
	vec2 off = (vec2(hash(cell + 7.1), hash(cell + 3.7)) - 0.5) * 0.7;
	float size = 0.05 + 0.09 * hash(cell + 1.9);
	return step(lucky, few) * smoothstep(size, 0.0, length(inside - off)) * (0.35 + hash(cell + 5.3));
}

void fragment() {
	vec3 way = normalize(world - CAMERA_POSITION_WORLD);
	float up = way.y;
	float around = atan(way.x, -way.z);
	vec3 color = mix(vec3(0.055, 0.085, 0.13), vec3(0.008, 0.013, 0.032), smoothstep(0.0, 0.6, up));
	color += vec3(0.16, 0.075, 0.05) * exp(-max(up, 0.0) * 13.0) * (0.45 + 0.55 * cos(around - 1.2)); // The town, past the hill.
	float band = value(way.xz * 3.0 + way.y) * value(way.xy * 7.0 + 4.0);
	float milky = smoothstep(0.34, 0.0, abs(dot(way, normalize(vec3(0.75, 0.25, 0.5))))) * band;
	float more = clamp(starlight - 1.0, 0.0, 1.0);
	color += vec3(0.05, 0.055, 0.075) * milky * min(starlight, 3.0);
	float clear = smoothstep(0.03, 0.25, up);
	float tremble = 0.85 + 0.15 * sin(TIME * 3.0 + around * 90.0 + up * 70.0);
	color += vec3(0.85, 0.9, 1.0) * (stars(way, 26.0, 0.16) + stars(way, 60.0, 0.10 + 0.14 * more) * (0.45 + 0.3 * more)) * clear * tremble * starlight;
	// With the stars out, the boards the night is painted on can just be made out.
	vec2 board = abs(fract(world.xz / vec2(2.4, 1.2)) - 0.5);
	color += vec3(0.012, 0.014, 0.018) * (1.0 - min(starlight, 1.0)) * step(0.494, max(board.x, board.y)) * step(0.35, up);
	// A moon four days short of full.
	vec3 moon = normalize(vec3(-0.72, 0.42, 0.62));
	float close = acos(clamp(dot(way, moon), -1.0, 1.0));
	vec3 side = normalize(cross(moon, vec3(0.0, 1.0, 0.0)));
	vec2 disc = vec2(dot(way, side), dot(way, cross(side, moon))) / 0.034;
	float face = smoothstep(1.0, 0.94, length(disc)) * smoothstep(-0.62, -0.42, disc.x / max(sqrt(max(1.0 - disc.y * disc.y, 0.0)), 0.05));
	color = mix(color, vec3(0.95, 0.9, 0.76) * (0.72 + 0.4 * value(disc * 2.2 + 9.0)), face);
	color += vec3(0.16, 0.17, 0.19) * exp(-close * 9.0) * 0.5;
	float near = acos(clamp(dot(way, normalize(satellite)), -1.0, 1.0));
	color += vec3(1.0, 0.95, 0.85) * satellite_light * (smoothstep(0.0032, 0.0008, near) * 2.4 + exp(-near * 220.0) * 0.35);
	// Hills, a line of trees, and the fields in front of them.
	float hill = 0.035 + 0.05 * value(vec2(around * 3.0, 1.0)) + 0.012 * value(vec2(around * 11.0, 4.0));
	float tree = 0.004 + 0.045 * value(vec2(around * 9.0, 8.0)) * value(vec2(around * 120.0, 2.0)) + 0.01 * value(vec2(around * 260.0, 6.0));
	color = mix(color, vec3(0.022, 0.028, 0.042), smoothstep(hill + 0.002, hill - 0.002, up));
	vec2 lit = vec2(floor(around * 90.0), floor(up * 160.0));
	vec2 lamp = fract(vec2(around * 90.0, up * 160.0)) - 0.5;
	color += vec3(1.0, 0.66, 0.3) * step(0.93, hash(lit)) * step(up, hill - 0.012) * step(0.005, up) * smoothstep(0.22, 0.0, length(lamp)) * 0.7;
	color = mix(color, vec3(0.007, 0.010, 0.013), smoothstep(tree + 0.002, tree - 0.002, up));
	color = mix(color, vec3(0.010, 0.014, 0.014), smoothstep(0.0, -0.05, up));
	ALBEDO = color;
}
