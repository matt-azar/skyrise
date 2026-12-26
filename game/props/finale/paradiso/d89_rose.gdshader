shader_type spatial;
// The ground of the great rose: a disc of clear lapis with gold circles, twelve places for the
// twelve notes, a small rose at its heart, and rays round it when it is whole.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

const float TURN = 6.2831853;
uniform vec4 panes[12]; // The color of each petal, and how much of it is there.
uniform float drawn = 0.0; // The circles alone.
uniform float whole = 0.0; // Everything.
uniform float beat = 0.0;
uniform float size = 16.0;

float line(float x, float half_wide) {
	float s = max(fwidth(x), 0.0008);
	return smoothstep(half_wide + s, half_wide - s, abs(x)) * clamp(half_wide * 2.5 / s, 0.0, 1.0);
}

float luck(vec2 p) {
	vec3 q = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0) * size;
	float r = length(p);
	if (r > 12.2) discard; // Past the longest ray.
	float a = atan(p.x, p.y);
	float slot = fract(a / TURN + 1.0) * 12.0;
	float number = mod(floor(slot + 0.5), 12.0);
	float off = slot - floor(slot + 0.5);
	vec3 mine = panes[int(number)].rgb;
	vec3 next = panes[int(mod(number + (off > 0.0 ? 1.0 : 11.0), 12.0))].rgb;
	vec3 gold = vec3(1.0, 0.46, 0.11);

	// The lapis, with stars between the petals.
	vec3 color = mix(vec3(0.018, 0.05, 0.30), vec3(0.008, 0.02, 0.13), smoothstep(2.0, 9.4, r));
	float cover = smoothstep(9.75, 9.6, r) * 0.92 * whole;
	float lines = max(line(r - 9.72, 0.05), max(line(r - 9.05, 0.016), line(r - 2.12, 0.03)));
	lines = max(lines, line(r - 9.35, 0.012));
	vec2 bead = vec2((fract(a / TURN * 96.0) - 0.5) / 96.0 * TURN * r, r - 9.54);
	lines = max(lines, smoothstep(0.10, 0.07, length(bead)) * whole);
	// Between each two petals a small ring, in the colors of both.
	float between = (abs(off) - 0.5) / 12.0 * TURN;
	vec2 q = vec2(sin(between) * r, cos(between) * r - 8.05);
	float small = length(q);
	vec3 both = mix(mine, next, smoothstep(-0.5, 0.5, q.x * -sign(off) * 2.0) * 0.5 + 0.25);
	lines = max(lines, line(small - 0.62, 0.028) * whole);
	vec2 inner_at = vec2(sin(between) * r, cos(between) * r - 5.9);
	float tiny = length(inner_at);
	lines = max(lines, line(tiny - 0.20, 0.02) * whole);
	color = mix(color, both * 0.6, smoothstep(0.60, 0.56, small) + smoothstep(0.19, 0.16, tiny));
	float star_a = atan(q.x, q.y);
	lines = max(lines, smoothstep(0.03, 0.0, small / 0.42 - mix(0.3, 1.0, pow(abs(cos(star_a * 4.0)), 5.0))) * whole);
	// The heart: twelve small petals of the same colors, turned in between.
	float leaf = 0.75 + 1.15 * pow(abs(cos((slot - 0.0) * 3.14159)), 0.7);
	float heart = smoothstep(leaf + 0.02, leaf - 0.02, r);
	color = mix(color, mine * mix(1.0, 0.5, r / 1.9), heart);
	lines = max(lines, max(line(r - leaf, 0.028), max(line(r - 0.72, 0.03), line(r - 0.60, 0.012))) * whole);
	color = mix(color, vec3(1.0, 0.86, 0.68) * 1.7, smoothstep(0.60, 0.30, r));
	// Rays beyond it, long and short by turns.
	float beam = fract(a / TURN * 48.0 + 0.5) - 0.5;
	float kind = mod(floor(a / TURN * 48.0 + 0.5) + 48.0, 4.0);
	float long_ = kind < 0.5 ? 12.0 : kind == 2.0 ? 11.4 : 10.9;
	float k = clamp((r - 9.95) / (long_ - 9.95), 0.0, 1.0);
	float ray = line(beam / 48.0 * TURN * r + (mod(kind, 2.0) > 0.5 ? 0.07 * sin(r * 5.0) * (1.0 - k) : 0.0), 0.055 * (1.0 - k)) * step(9.95, r) * step(k, 0.999);
	float shown = max(lines * max(drawn * 0.55, whole), ray * whole * (0.75 + 0.25 * beat));
	color = mix(color, gold * (0.85 + beat * 0.6), shown);
	color += gold * exp(-pow(abs((r - 9.8) * 0.5), 2.0)) * whole * 0.10 * step(9.8, r);
	ALBEDO = color * (1.0 + beat * 0.3);
	ALPHA = clamp(max(cover, shown), 0.0, 1.0) * smoothstep(size, size - 0.5, r);
}
