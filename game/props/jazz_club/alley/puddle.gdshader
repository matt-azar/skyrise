shader_type spatial;
render_mode blend_mix, shadows_disabled, ambient_light_disabled;
// Rain on the cobbles. It works out what stands where the eye is thrown back to: the neon sign, the
// lamp post, the lit window, the stage door's lamp and the bulbs in the ceiling.
uniform sampler2D sign_picture : filter_linear_mipmap, repeat_disable;
uniform vec3 power = vec3(1.0, 1.0, 0.0); // The letters, the moon, and the letter that fails.
uniform float stars = 1.0;
uniform float rain = 0.0;
uniform float seed = 0.0;
uniform float ground = 0.0;
uniform float flows = 0.0; // Along the gutter instead.

float lump(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.9, 78.2)), dot(i + vec2(1, 0), vec2(12.9, 78.2)), dot(i + vec2(0, 1), vec2(12.9, 78.2)), dot(i + vec2(1, 1), vec2(12.9, 78.2)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

// How the surface leans under rings from falling drops, one drop in each cell at a time.
vec2 rings(vec2 at) {
	vec2 cell = floor(at), lean = vec2(0.0);
	float n = fract(sin(dot(cell, vec2(41.3, 289.1))) * 43758.5);
	float beat = TIME * (0.9 + n * 0.5) + n * 17.0;
	float m = fract(sin(dot(cell + floor(beat), vec2(17.3, 91.7))) * 15731.7);
	vec2 off = fract(at) - vec2(0.3 + 0.4 * m, 0.3 + 0.4 * fract(m * 7.3));
	float away = length(off), t = fract(beat);
	float ring = sin((away - t * 0.42) * 55.0) * exp(-abs(away - t * 0.42) * 22.0) * (1.0 - t) * smoothstep(0.5, 0.35, away);
	return off / max(away, 0.001) * ring;
}

float spot(vec3 from, vec3 way, vec3 lamp, float size) {
	vec3 to = lamp - from;
	float along = max(dot(to, way), 0.0);
	float miss = length(to - way * along) / size;
	return exp(-miss * miss) + 0.12 / (1.0 + miss * miss);
}

void fragment() {
	vec3 here = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 at = UV * 2.0 - 1.0;
	float edge = 1.0 - length(at) - (lump(at * 2.6 + seed) * 0.6 + lump(at * 7.0 + seed * 3.0) * 0.22) * 0.72;
	edge = mix(edge, 0.1 * lump(here.xz * vec2(3.0, 9.0)) + 0.9 - abs(at.y), flows);
	float wet = smoothstep(0.0, 0.05, edge);
	float damp = smoothstep(-0.2, 0.03, edge);
	vec2 ground_at = here.xz;
	vec2 lean = (vec2(lump(ground_at * 9.0 + TIME * 0.4), lump(ground_at * 9.0 + 9.0 - TIME * 0.35)) - 0.5) * (0.018 + 0.05 * rain);
	lean += (vec2(lump(vec2(ground_at.x * 7.0 - TIME * 2.2, ground_at.y * 22.0)), lump(vec2(ground_at.x * 9.0 - TIME * 2.6, ground_at.y * 18.0 + 5.0))) - 0.5) * 0.2 * flows;
	lean += (rings(ground_at * 4.2) + rings(ground_at * 5.7 + 3.1)) * 0.3 * rain;
	vec3 eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 up = normalize(vec3(lean.x, 1.0, lean.y));
	vec3 way = reflect(-eye, up);
	vec3 from = vec3(here.x, 0.0, here.z);
	vec3 seen = vec3(0.004, 0.005, 0.010) + vec3(0.016, 0.014, 0.02) * smoothstep(0.7, 0.0, way.y);
	if (way.x > 0.02) { // The sign, on the wall at x 19.7.
		vec3 p = from + way * ((19.7 - from.x) / way.x);
		vec2 on = vec2((p.z + 9.0) / 3.7 + 0.5, 1.0 - (p.y - 3.05) / 1.75);
		vec3 lit = textureLod(sign_picture, clamp(on, 0.0, 1.0), 1.0).rgb * power * step(0.0, on.x) * step(on.x, 1.0) * step(0.0, on.y) * step(on.y, 1.0);
		seen += (lit.r + lit.b) * vec3(1.6, 0.42, 0.24) + lit.g * vec3(0.25, 0.5, 1.7);
	}
	if (way.z < -0.02) { // The window across the way.
		vec3 p = from + way * ((-11.5 - from.z) / way.z);
		vec2 off = abs(p.xy - vec2(12.3, 3.7)) - vec2(0.5, 0.64);
		seen += vec3(0.95, 0.62, 0.3) * 0.5 * smoothstep(0.06, -0.02, max(off.x, off.y)) * smoothstep(0.0, 0.04, abs(p.x - 12.3)) * step(from.z, -11.5 + 20.0);
	}
	seen += vec3(1.5, 1.1, 0.65) * spot(from, way, vec3(14.5, 3.23, -10.95), 0.16);
	seen += vec3(1.3, 0.95, 0.55) * spot(from, way, vec3(9.0, 3.0, -6.55), 0.13);
	if (way.y > 0.05) {
		vec2 roof = (from + way * (5.2 / way.y)).xz * 0.8;
		vec2 cell = floor(roof);
		float n = fract(sin(dot(cell, vec2(12.9, 78.2))) * 43758.5);
		seen += vec3(1.0, 0.85, 0.6) * smoothstep(0.05, 0.0, length(fract(roof) - 0.3 - 0.4 * n)) * 0.6 * step(0.72, n) * stars * smoothstep(0.1, 0.4, way.y);
	}
	float glance = 0.34 + 0.66 * pow(1.0 - clamp(dot(up, eye), 0.0, 1.0), 3.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	EMISSION = seen * glance * wet * 1.25;
	ALBEDO = vec3(0.012, 0.012, 0.014);
	ROUGHNESS = mix(0.6, 0.06, wet);
	SPECULAR = mix(0.2, 0.6, wet);
	ALPHA = mix(damp * 0.5, 0.93, wet);
}
