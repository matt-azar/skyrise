shader_type spatial;
render_mode unshaded, shadows_disabled;
// A dome of painted glass behind a round hole in the ceiling. There is only a flat
// disc: where the eye's ray would meet a drum and a dome above it is worked out here,
// so it looks deep from everywhere. Positions are from the middle of the hole.

uniform sampler2D glass : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 middle; // World position of the hole.
uniform float radius = 2.75;
uniform float drum = 0.34;
uniform float rise = 1.55;
uniform float evening = 1.0; // The light outside.
uniform float gas = 1.0; // The light from the room below.
uniform float bloom = 0.0; // 0 to 1: the whole glass lit, from the middle outward.
uniform vec3 beam_from; // The lantern's mirror and where it points.
uniform vec3 beam_way = vec3(0.0, 1.0, 0.0);
uniform float beam = 0.0;

varying vec3 at;
varying vec3 eye;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - middle;
	eye = CAMERA_POSITION_WORLD - middle;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x), mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

void fragment() {
	if (length(at.xz) > radius) {
		discard;
	}
	vec3 way = normalize(at - eye);
	float a = max(dot(way.xz, way.xz), 0.00001);
	float b = dot(at.xz, way.xz);
	float to_drum = (-b + sqrt(max(b * b - a * (dot(at.xz, at.xz) - radius * radius), 0.0))) / a;
	float ball = (radius * radius + rise * rise) / (2.0 * rise);
	vec3 from_ball = at - vec3(0.0, drum + rise - ball, 0.0);
	float c = dot(from_ball, way);
	float to_dome = -c + sqrt(max(c * c - dot(from_ball, from_ball) + ball * ball, 0.0));
	vec3 warm = vec3(1.0, 0.72, 0.42);
	vec3 color;
	bool is_drum = to_drum * way.y < drum;
	vec3 p = at + way * (is_drum ? to_drum : to_dome);
	float turn = atan(p.x, p.z) / TAU;
	float out_from = length(p.xz) / radius;
	// The same map everywhere, or the seam where the drum ends would show.
	vec2 uv = vec2(p.x, -p.z) / radius * 0.4985 + 0.5;
	vec4 pane = texture(glass, uv);
	float wave = smoothstep(0.0, 0.18, bloom * 1.25 - out_from);
	float breath = 0.92 + 0.08 * sin(TIME * 1.05);
	float lit_all = wave * breath * 1.55;
	if (is_drum) { // Oak panels between the ribs, with a gilded bead above them.
		float cell = abs(fract(turn * 32.0) - 0.5) * 2.0;
		float high = p.y / drum;
		float frame = max(smoothstep(0.80, 0.84, cell), max(smoothstep(0.80, 0.84, high), 1.0 - smoothstep(0.14, 0.18, high)));
		float edge = max(1.0 - smoothstep(0.0, 0.05, abs(cell - 0.80)), 1.0 - smoothstep(0.0, 0.05, abs(high - 0.17)));
		vec3 wood = mix(vec3(0.105, 0.052, 0.026), vec3(0.17, 0.086, 0.042), frame) * (0.85 + 0.3 * soft(vec2(turn * 900.0, high * 3.0)));
		wood = mix(wood, wood * 0.35, edge);
		wood = mix(wood, vec3(0.62, 0.40, 0.13), smoothstep(0.92, 0.95, high));
		color = wood * (warm * (0.10 + 0.55 * gas) + vec3(0.10, 0.13, 0.22) * evening + vec3(0.6, 0.55, 0.5) * lit_all);
	} else {
		float sky_up = smoothstep(0.10, 0.85, way.y);
		vec3 west = mix(vec3(1.30, 0.62, 0.26), vec3(0.60, 0.42, 0.52), smoothstep(-0.7, 0.5, dot(normalize(way.xz + vec2(0.0001)), vec2(0.35, 0.94))));
		vec3 sky = mix(west, vec3(0.30, 0.42, 0.86), sky_up);
		// Clouds going over, slowly. There is a linen cupboard up there.
		vec2 drift = way.xz / max(way.y, 0.15) * 1.3 + vec2(TIME * 0.010, TIME * 0.006);
		sky *= 0.72 + 0.62 * soft(drift * 1.6) * soft(drift * 3.7 + 4.0) + 0.16 * soft(drift * 7.0);
		vec3 tint = pow(pane.rgb, vec3(1.15));
		vec3 to_eye = p - beam_from;
		float close = dot(normalize(to_eye), beam_way);
		float spot = beam * (smoothstep(0.9890, 0.9925, close) * 1.9 + pow(max(close, 0.0), 70.0) * 0.28);
		vec3 light = sky * evening * 0.62 + vec3(1.0, 0.95, 0.85) * spot + vec3(1.0, 0.93, 0.80) * lit_all;
		color = tint * light * pane.a * 1.5 + pane.rgb * warm * gas * 0.035;
		// Iron ribs, nearer than the glass and lit a little by it.
		float rib = abs(fract(turn * 16.0) - 0.5) / 16.0 * TAU * out_from * radius;
		rib = abs(rib - PI / 16.0 * out_from * radius);
		float hoop = min(abs(out_from - 0.632), min(abs(out_from - 0.915) * 1.0, abs(out_from - 0.985))) * radius;
		float iron = 1.0 - smoothstep(0.024, 0.030, min(rib + (out_from < 0.24 ? 1.0 : 0.0), min(hoop, abs(out_from - 0.235) * radius)));
		float round_iron = 1.0 - min(rib, hoop) / 0.03;
		color = mix(color, vec3(0.030, 0.026, 0.024) + warm * gas * 0.05 * max(round_iron, 0.0) + vec3(0.05, 0.045, 0.04) * (evening + lit_all + spot) * max(round_iron, 0.0), iron);
		color *= mix(0.55, 1.0, smoothstep(0.0, 0.10, 1.0 - out_from)); // The drum shades the edge.
	}
	ALBEDO = color;
}
