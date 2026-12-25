shader_type spatial;
// The wing that lies on the page: broad feathers of white gold, one over the other, bright from within.
// It comes into being from the gate down to the page. UV is across and along a feather.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p92_heaven.gdshaderinc"

uniform float reveal = 1.0;
uniform vec2 seen = vec2(1.0, 1.0);
uniform vec3 player = vec3(0.0, -100.0, 0.0);

varying vec3 place;
varying vec3 facing;

float dice(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float v = UV.x;
	float edge = abs(v);
	float along = UV.y; // In meters.
	float layer = COLOR.g;
	float luck = COLOR.b;
	float share = COLOR.a; // From root to tip.
	float down = 1.0 - (place.z + 44.0) / 46.0; // 1 at the gate, 0 at the foot.
	float grain = dice(floor(place.xz * 9.0));
	float front = reveal * 1.25 - (1.0 - down);
	if (front < grain * 0.16) {
		discard;
	}
	vec3 n = normalize(facing);
	n *= dot(n, normalize(CAMERA_POSITION_WORLD - place)) < -0.2 ? -1.0 : 1.0;
	float barb = (along - edge * 1.15) * 10.0;
	float wide = fwidth(barb);
	float soft = clamp(1.3 - wide * 1.3, 0.0, 1.0);
	float wave = sin(barb * TAU * 0.5);
	vec3 right = normalize(vec3(1.0, 0.0, 0.0) - n * n.x);
	vec3 ahead = cross(right, n);
	vec3 bent = normalize(n + (ahead * 0.8 - right * sign(v) * 0.6) * wave * 0.13 * soft + right * v * 0.35);
	float shaft = smoothstep(0.075, 0.035, edge);
	float split = smoothstep(0.93, 0.99, dice(vec2(floor(barb * 0.25), floor(luck * 50.0) + sign(v)))) * smoothstep(0.35, 0.9, edge);
	float rim = smoothstep(0.86, 0.97, edge);
	vec3 white = mix(vec3(0.86, 0.87, 0.90), vec3(0.95, 0.80, 0.55), 0.25 + 0.35 * luck + 0.25 * layer);
	vec3 color = mix(white * (0.93 + 0.07 * wave * soft), vec3(0.96, 0.66, 0.26), max(shaft, rim * 0.7));
	color *= 1.0 - split * 0.55;
	float bar = smoothstep(0.35, 0.75, 0.5 + 0.5 * sin(along * 1.9 + edge * 1.2 + luck * 9.0));
	color = mix(color, vec3(0.20, 0.27, 0.50), bar * 0.62 * (1.0 - shaft) * smoothstep(1.0, 0.5, edge + rim)); // Barred with silver in shade.
	float open = COLOR.r * mix(0.40, 1.0, smoothstep(-1.0, -0.25, v)) * mix(1.0, 0.6, smoothstep(0.6, 1.0, v));
	color = mix(color, vec3(0.95, 0.72, 0.38), (1.0 - share) * 0.30 + luck * 0.10); // Warmer toward the root.
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 light = finale_light(place, bent, open, seen, 0.15);
	vec3 mirrored = heaven_soft(reflect(-view, bent));
	float bars = 0.5 + 0.5 * sin(along * 1.25 + luck * 9.0);
	float inner = (0.04 + 0.13 * share * share + 0.05 * bars) * (0.8 + 0.2 * wave * soft) + shaft * 0.45 + rim * 0.30;
	inner *= 0.85 + 0.2 * sin(TIME * 0.8 + along * 0.22 - luck * 6.0);
	float step_ = exp(-distance(place, player) * 0.8); // Brighter under the feet.
	float fresh = smoothstep(0.30, 0.0, front) * step(reveal, 0.999);
	vec3 gold = vec3(1.0, 0.76, 0.40);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	ROUGHNESS = 1.0;
	EMISSION = color * light * 0.75 + mirrored * color * (0.22 + 0.4 * max(shaft, rim)) * open + mix(gold, vec3(1.0, 0.93, 0.8), 0.4) * (inner * mix(0.55, 1.0, dusk) + step_ * 0.5) * open + vec3(2.2, 1.8, 1.1) * fresh;
}
