shader_type spatial;
// The sparks that run along the beams, "level and aslant and swift and slow". One quad for each. Where
// each is comes from its own numbers and the time, so nothing has to be moved by a script.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 meet = vec3(0.0, 19.4, -4.0);
uniform vec3 knee = vec3(0.0, -0.1, 6.2);
uniform vec3 foot = vec3(0.0, -18.4, 35.0);
uniform vec3 near_gate = vec3(0.0, -14.0, 53.5);
uniform float reach = 54.0;
uniform float energy = 1.0;
uniform float least = 0.0042;
uniform float pulse = -10.0;
uniform float burst : hint_range(0.0, 1.0) = 0.0; // They leave the beams and fill the bowl.
uniform vec3 who = vec3(0.0, -100.0, 0.0);
uniform float gather : hint_range(0.0, 1.0) = 0.0; // How far they come round the player.
uniform vec3 white : source_color = vec3(1.0, 0.96, 0.92);
uniform vec3 rose : source_color = vec3(1.0, 0.5, 0.45);
uniform float ground = 0.0;
uniform vec4 mine = vec4(0.0, -100.0, 0.0, 0.0); // The player's own light: those that pass it take its gold.

varying vec3 tone;
varying float big;

vec3 along(float s, float upright) {
	if (upright < 0.5)
		return meet + vec3(s * reach, 0.0, 0.0);
	if (s > 0.0)
		return meet + vec3(0.0, s * reach, 0.0);
	float gone = -s * (length(knee) + distance(foot, knee) + distance(near_gate, foot));
	if (gone < length(knee))
		return meet + normalize(knee) * gone;
	gone -= length(knee);
	if (gone < distance(foot, knee))
		return meet + knee + normalize(foot - knee) * gone;
	return meet + foot + normalize(near_gate - foot) * (gone - distance(foot, knee));
}

void vertex() {
	vec4 own = INSTANCE_CUSTOM; // Where it starts, how fast, how far aside, and a chance.
	vec4 more = COLOR; // Which beam, its angle round it, how big, how bright.
	float t = TIME;
	float speed = (own.y - 0.5) * 0.06;
	speed += sign(speed) * 0.005;
	float s = fract(own.x + t * speed * 0.5) * 2.0 - 1.0;
	vec3 at = along(s, more.x);
	float turn = more.y * 6.2832 + t * (own.w - 0.5) * 0.5 + s * 3.0;
	float aside = own.z * mix(3.6, 1.35, sqrt(abs(s))) * (1.0 + 2.2 * smoothstep(0.88, 1.0, s) * step(0.5, more.x)) * (1.0 + 0.2 * sin(t * 0.7 + own.w * 40.0));
	vec3 one = more.x < 0.5 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	vec3 other = more.x > 0.5 && s < 0.0 ? vec3(0.0, 0.885, 0.466) : vec3(0.0, 0.0, 1.0);
	at += (one * cos(turn) + other * sin(turn)) * aside;
	at += vec3(sin(t * 1.3 + own.w * 60.0), sin(t * 1.1 + own.x * 60.0), cos(t * 0.9 + own.z * 60.0)) * 0.06;
	float bright = (0.2 + 0.8 * more.w * more.w) * (1.0 + 1.9 * exp(-abs(s) * 16.0)); // They lighten as they meet.
	bright *= (more.x > 0.5 && s > 0.0 ? smoothstep(1.0, 0.97, s) : smoothstep(1.0, 0.75, abs(s)) * mix(1.0, 0.6, abs(s))) * (more.x > 0.5 ? smoothstep(-0.78, -0.55, s) * 0.8 + 0.2 : 1.0);
	bright *= 0.62 + 0.38 * sin(t * (1.2 + own.w * 2.6) + own.x * 90.0);
	float from = abs(s) * reach;
	bright *= 1.0 + 4.0 * exp(-pow(abs((from - pulse) * 0.35), 2.0)) * step(0.0, pulse);
	// Out over the bowl, each at its own time, and back.
	float go = smoothstep(own.w * 0.45, own.w * 0.45 + 0.55, burst);
	float round_ = own.x * 6.2832 * 7.0 + t * 0.05 * (1.0 - own.z * 0.5) + go * 0.8;
	float out_ = 7.0 + 47.0 * sqrt(fract(own.w * 7.3 + more.y));
	vec3 spread = vec3(sin(round_) * out_, 0.0, meet.z + cos(round_) * out_);
	spread.y = ground + max(out_ - 37.0, 0.0) * 0.265 + 0.5 + 15.0 * pow(fract(more.y * 5.1 + own.y), 2.2) + sin(t * 0.8 + own.w * 30.0) * 0.25;
	vec3 arc = mix(at, spread, go) + vec3(0.0, sin(go * 3.1416) * 5.0, 0.0);
	at = arc;
	bright *= 1.0 + go * 0.5;
	// Round the player they make room, and turn about them.
	vec3 off = at - who;
	float close = length(off);
	float held = gather * smoothstep(4.5, 1.2, close);
	float spin = held * (t * (0.5 + own.w * 0.6) + 2.0);
	off.xz = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * off.xz;
	off = normalize(off + vec3(0.001)) * max(close, mix(0.0, 1.15 + own.w * 0.9, smoothstep(0.0, 0.3, gather)));
	at = who + off;
	float far = distance(at, CAMERA_POSITION_WORLD);
	big = step(0.93, more.z);
	float size = mix(0.03 + 0.07 * more.z, 0.42 + 0.2 * own.w, big);
	size = max(size, far * mix(least * (0.85 + 2.2 * more.z), 0.011 + 0.009 * own.w, big)); // From afar they can still be told apart.
	bright *= smoothstep(0.7, 2.4, far);
	tone = mix(white, rose, smoothstep(0.55, 1.0, own.z / 2.0) * 0.8) * bright * energy;
	float gilt = mine.w * exp(-dot(at - mine.xyz, at - mine.xyz) * 0.09);
	tone = mix(tone, vec3(1.0, 0.42, 0.06) * dot(tone, vec3(0.4)), gilt);
	VERTEX = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float small = exp(-r * r * 22.0) * 1.5 + exp(-r * r * 5.0) * 0.4;
	float a = atan(p.y, p.x);
	float fine = pow(abs(cos(a * 4.0)), 40.0) * exp(-r * 4.5) * 0.7;
	float large = exp(-r * r * 160.0) * 4.0 + exp(-r * 6.0) * 0.55 + fine * smoothstep(0.02, 0.1, r) + exp(-pow(abs((r - 0.5) * 40.0), 2.0)) * 0.12;
	ALBEDO = tone * mix(small, large, big) * smoothstep(1.0, 0.75, r) * 1.7;
	ALPHA = 1.0;
}
