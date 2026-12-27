shader_type spatial;
render_mode unshaded, shadows_disabled;
// The black floor of the cloud chamber, seen through fog, with up to 14 trails on it.
// Each trail is a line that may bend. `lines` has its ends, from -1 to 1 across the
// glass. `looks` has its age (0 to 1, or 2 for none), width, bend and color.

uniform vec4 lines[14];
uniform vec4 looks[14];
uniform float light = 1.0;
uniform float time = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float fog(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	if (dot(at, at) > 1.0) discard;
	float drift = fog(at * 3.0 + vec2(time * 0.13, -time * 0.05)) * 0.6 + fog(at * 7.0 - vec2(time * 0.09, time * 0.17)) * 0.4;
	vec3 color = vec3(0.012, 0.014, 0.018) + vec3(0.05, 0.058, 0.066) * drift * light;
	float rough = fog(at * 40.0 + time * 0.4);
	for (int i = 0; i < 14; i++) {
		vec4 look = looks[i];
		if (look.x > 1.0) continue;
		vec2 a = lines[i].xy, way = lines[i].zw - lines[i].xy;
		float span = max(dot(way, way), 0.0001);
		vec2 off = at - a + vec2(drift - 0.5, fog(at * 5.0 + 9.0 + time * 0.1) - 0.5) * 0.07 * look.x;
		float t = dot(off, way) / span;
		float side = dot(off, vec2(-way.y, way.x)) / sqrt(span);
		float d = abs(side - look.z * t * t * step(0.0, t));
		d += max(max(-t, t - min(1.0, look.x * 40.0)), 0.0) * sqrt(span);
		float wide = look.y * (1.0 + look.x * 3.0);
		float glow = smoothstep(wide, wide * 0.15, d) * (1.0 - look.x) * (0.55 + 0.6 * rough);
		color += mix(vec3(0.82, 0.88, 0.95), vec3(0.72, 0.6, 1.0), look.w) * glow * light;
	}
	ALBEDO = color * smoothstep(1.0, 0.97, length(at));
}
