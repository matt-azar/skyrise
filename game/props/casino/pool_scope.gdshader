shader_type spatial;
// What the telescope shows. `aim` is where it points, in degrees, and `sharp` how well it is focused.
render_mode unshaded, shadows_disabled;

uniform vec2 aim = vec2(0.0);
uniform float blur = 0.0;
uniform float reach = 5.0; // Degrees from the middle to the edge
uniform sampler2D sky_picture : filter_linear_mipmap, repeat_enable;

float disc(vec2 p, float r, float soft) {
	return 1.0 - smoothstep(r - soft, r + soft, length(p));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 at = (UV - 0.5) * 2.0;
	at.y = -at.y;
	float away = length(at);
	if (away > 1.0) {
		discard;
	}
	vec2 sky = aim + at * reach * (1.0 + 0.12 * away * away);
	float soft = 0.03 + blur * 0.8;
	vec3 star = textureLod(sky_picture, sky * 0.045, blur * 4.0).rgb;
	vec3 color = vec3(0.012, 0.018, 0.05) + star.b * star.b * vec3(0.02, 0.03, 0.07) + star.r * vec3(0.8, 0.85, 1.0) + star.g * vec3(1.6, 1.4, 1.1);
	// The comet, at (0, 0)
	vec2 p = sky;
	vec2 axis = normalize(vec2(-0.9, 0.44));
	float t = dot(p, axis);
	float side = dot(p, vec2(-axis.y, axis.x));
	float spread = 0.22 + max(t, 0.0) * 0.2 + blur;
	float tail = exp(-side * side / (spread * spread)) * smoothstep(-0.4, 0.5, t) * exp(-max(t, 0.0) * 0.16);
	tail *= 0.75 + 0.25 * value(vec2(side / spread * 5.0, t * 0.7 - TIME * 0.25));
	color += vec3(1.0, 0.78, 0.46) * tail + vec3(2.0, 1.8, 1.4) * exp(-dot(p, p) / (0.05 + blur)) + vec3(0.7, 0.8, 1.0) * exp(-dot(p, p) * 0.5) * 0.45;
	// The ringed planet, at (24, 9)
	p = sky - vec2(24.0, 9.0);
	p = mat2(vec2(0.94, -0.34), vec2(0.34, 0.94)) * p;
	float ball = disc(p, 1.0, soft);
	float ring = length(p * vec2(1.0, 3.2));
	float band = smoothstep(1.35 - soft, 1.35 + soft, ring) * (1.0 - smoothstep(2.3 - soft, 2.3 + soft, ring)) * (1.0 - 0.8 * smoothstep(0.09 + soft, 0.0, abs(ring - 1.95)));
	color = mix(color, vec3(0.85, 0.66, 0.38) * (0.8 + 0.2 * sin(p.y * 9.0)) * (0.55 + 0.45 * dot(p, vec2(0.6, 0.5))), ball);
	color = mix(color, vec3(0.95, 0.82, 0.58), band * (p.y > 0.0 ? 1.0 - ball : 1.0) * 0.9);
	// The banded one with four moons, at (-21, 12)
	p = sky - vec2(-21.0, 12.0);
	ball = disc(p, 1.25, soft);
	vec3 stripes = mix(vec3(0.9, 0.78, 0.6), vec3(0.62, 0.36, 0.22), smoothstep(0.35, 0.65, value(vec2(p.x * 0.9 + TIME * 0.02, p.y * 5.0))));
	stripes = mix(stripes, vec3(0.75, 0.22, 0.12), disc((p - vec2(0.45, -0.45)) * vec2(1.0, 1.7), 0.24, 0.05));
	color = mix(color, stripes * (0.7 + 0.35 * dot(p, vec2(0.4, 0.4))), ball);
	color += vec3(1.3) * (disc(p - vec2(-2.4, 0.15), 0.07, soft * 0.7) + disc(p - vec2(2.0, -0.1), 0.06, soft * 0.7) + disc(p - vec2(3.3, -0.2), 0.08, soft * 0.7) + disc(p - vec2(-3.9, 0.3), 0.06, soft * 0.7));
	// The moon, at (13, -11)
	p = sky - vec2(13.0, -11.0);
	ball = disc(p, 3.0, soft);
	float gray = 0.62 + 0.35 * value(p * 0.9 + 3.0) - 0.22 * smoothstep(0.5, 0.75, value(p * 0.6 + 9.0));
	for (int i = 0; i < 9; i++) {
		vec2 crater = (vec2(hash(vec2(float(i), 1.0)), hash(vec2(float(i), 2.0))) - 0.5) * 4.0;
		float r = 0.16 + 0.35 * hash(vec2(float(i), 3.0));
		float d = length(p - crater);
		gray += (smoothstep(r * 0.25, 0.0, abs(d - r)) * 0.22 - disc(p - crater, r, 0.05) * 0.12) * (1.0 - blur);
	}
	color = mix(color, vec3(0.95, 0.93, 0.85) * gray * smoothstep(-2.2, 1.0, p.x + p.y * 0.3), ball);
	// Two stars that go round each other, at (-12, -10)
	p = sky - vec2(-12.0, -10.0);
	vec2 round_way = vec2(cos(TIME * 0.2), sin(TIME * 0.2)) * 0.55;
	color += vec3(1.9, 1.1, 0.4) * exp(-dot(p - round_way, p - round_way) / (0.02 + blur * 0.6)) + vec3(0.6, 1.0, 2.2) * exp(-dot(p + round_way, p + round_way) / (0.015 + blur * 0.6));
	// Something with one lit window, at (2, 17)
	p = sky - vec2(2.0, 17.0);
	if (max(abs(p.x) * 0.9, abs(p.y) - 1.8) < 0.5) {
		vec2 cell = fract(p * vec2(4.0, 4.0)) - 0.5;
		color = vec3(0.03, 0.035, 0.06);
		vec2 id = floor(p * 4.0);
		float lit = id == vec2(0.0, 3.0) ? 1.6 : 0.09;
		color += vec3(1.0, 0.75, 0.4) * lit * step(max(abs(cell.x), abs(cell.y)), 0.28);
	}
	// Cross hairs and the edge of the tube
	float hair = 1.0 - smoothstep(0.002, 0.005, min(abs(at.x), abs(at.y)));
	color = mix(color, vec3(0.35, 0.08, 0.05), hair * step(0.06, away) * 0.55);
	color *= 1.0 - smoothstep(0.82, 1.0, away);
	ALBEDO = color;
}
