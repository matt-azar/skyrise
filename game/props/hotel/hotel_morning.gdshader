shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
// Everything outside the window of room 2508. It is always ten past six.

#include "elsewhere.gdshaderinc"

uniform int kind = 0; // 0 a thing, 1 the ground, 2 a shadow on the ground, 3 the sky, 4 a sign
uniform float ground = 0.0;
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;

const vec3 SUN = vec3(0.945, 0.148, 0.29); // Toward it.
const vec3 SUNLIGHT = vec3(2.7, 1.75, 0.92);
const vec3 SKYLIGHT = vec3(0.42, 0.52, 0.70);

varying vec3 world;
varying vec3 upward;

float hash(vec2 p) {
	p = round(p * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float soft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

vec3 sky(vec3 way) {
	float up = max(way.y, 0.0);
	float near = max(dot(way, normalize(SUN)), 0.0);
	vec3 color = mix(vec3(1.35, 0.78, 0.38), vec3(0.62, 0.80, 0.98), smoothstep(0.0, 0.22, up));
	color = mix(color, vec3(0.14, 0.36, 0.82), smoothstep(0.12, 0.9, up));
	color += vec3(1.0, 0.55, 0.22) * pow(near, 7.0) * 0.45 * exp(-up * 2.0);
	color += vec3(1.0, 0.75, 0.42) * (pow(near, 60.0) * 0.6 + pow(near, 600.0) * 2.5);
	color += vec3(9.0, 7.5, 5.0) * smoothstep(0.99955, 0.9997, near);
	return color;
}

// A band that keeps its width far away without shimmering.
float stripe(float at, float middle, float wide) {
	float blur = fwidth(at) + 0.01;
	return smoothstep(wide * 0.5 + blur, wide * 0.5 - blur, abs(at - middle)) * min(1.0, wide / blur);
}

vec3 land(vec2 at) {
	float grain = soft_noise(at * 14.0) * 0.5 + soft_noise(at * 3.1) * 0.5;
	float broad = soft_noise(at * 0.09) * 0.6 + soft_noise(at * 0.31) * 0.4;
	vec3 color = mix(vec3(0.42, 0.33, 0.17), vec3(0.30, 0.29, 0.13), broad) * (0.75 + 0.5 * grain);
	float lot = step(17.6, at.x) * step(at.x, 40.5) * step(-32.0, at.y) * step(at.y, 36.0);
	float drive = step(40.0, at.x) * step(at.x, 47.0) * step(abs(at.y + 14.0), 5.0);
	float road = step(46.0, at.x) * step(at.x, 54.6);
	vec3 asphalt = vec3(0.12, 0.108, 0.10) * (0.8 + 0.35 * grain) * (0.85 + 0.3 * broad);
	float crack = smoothstep(0.03, 0.0, abs(soft_noise(at * 0.55) - 0.5)) * 0.4;
	color = mix(color, asphalt * (1.0 - crack), max(max(lot, drive), road));
	// Parking places, the walk along the rooms, and the lines on the road.
	float places = stripe(mod(at.y + 1.45, 2.9), 1.45, 0.11) * step(19.1, at.x) * step(at.x, 24.4) * lot;
	color = mix(color, vec3(0.72, 0.70, 0.62) * (0.7 + 0.3 * grain), places);
	float walk = step(at.x, 17.6) * step(10.0, at.x);
	color = mix(color, vec3(0.44, 0.42, 0.38) * (0.85 + 0.2 * grain) * (1.0 - 0.5 * stripe(mod(at.y, 1.5), 0.75, 0.02)), walk);
	float edges = (stripe(at.x, 46.45, 0.13) + stripe(at.x, 54.15, 0.13)) * road;
	float middle = (stripe(at.x, 50.2, 0.12) + stripe(at.x, 50.5, 0.12) * step(mod(at.y, 12.0), 5.0)) * road;
	color = mix(color, vec3(0.75, 0.74, 0.70), edges);
	color = mix(color, vec3(0.78, 0.56, 0.14), min(middle, 1.0));
	return color;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	upward = MODEL_NORMAL_MATRIX * NORMAL;
	if (kind == 2) {
		float high = max(world.y - ground, 0.0);
		world = world - SUN * high / SUN.y;
		world.y = ground + 0.03;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	}
}

void fragment() {
	float depth = FRAGCOORD.z;
	if (!elsewhere(world, CAMERA_POSITION_WORLD, VIEW_MATRIX, PROJECTION_MATRIX, depth)) {
		discard;
	}
	DEPTH = depth;
	vec3 way = world - CAMERA_POSITION_WORLD;
	float far = length(way);
	way /= far;
	if (kind == 3) {
		vec3 color = sky(way);
		// Hills too far off to have any green left in them.
		float turn = atan(way.z, way.x);
		float hill = 0.012 + 0.016 * soft_noise(vec2(turn * 9.0, 2.0)) + 0.007 * soft_noise(vec2(turn * 31.0, 5.0));
		color = mix(color, mix(vec3(0.50, 0.50, 0.60), vec3(1.05, 0.74, 0.50), pow(max(dot(way, normalize(SUN)), 0.0), 8.0)), smoothstep(0.0015, -0.0015, way.y - hill) * 0.75);
		ALBEDO = color;
	} else {
		vec3 facing = normalize(upward);
		facing *= dot(facing, way) > 0.0 ? -1.0 : 1.0;
		vec3 color = pow(COLOR.rgb, vec3(1.75));
		float lit = max(dot(facing, normalize(SUN)), 0.0);
		vec3 light = SKYLIGHT * (0.55 + 0.45 * facing.y) + vec3(0.20, 0.13, 0.07) * (0.5 - 0.5 * facing.y);
		if (kind == 1 || kind == 2) {
			color = pow(land(world.xz), vec3(1.25)) * 1.15;
			lit = kind == 1 ? 0.42 : 0.0;
			light = SKYLIGHT * 0.9;
		} else if (kind == 4) {
			color = texture(picture, UV).rgb;
			light += vec3(0.35);
			light += vec3(3.0, 0.4, 0.2) * step(0.72, UV.y) * step(0.45, color.r) * step(color.g, 0.45);
		}
		vec3 shown = color * (light + SUNLIGHT * lit);
		// COLOR.a below 1 is glass or chrome: it shows some sky.
		if (kind == 0) {
			vec3 back = reflect(way, facing);
			shown = mix(sky(vec3(back.x, abs(back.y), back.z)) * 0.8, shown, COLOR.a);
		}
		float haze = 1.0 - exp(-far * 0.0011);
		vec3 level = normalize(vec3(way.x, 0.02, way.z));
		ALBEDO = mix(shown, sky(level) * 0.92, haze);
	}
}
