shader_type spatial;
// Burning spirit, on an upright wall bent into a ring. It has no picture coordinates:
// the way round is worked out from where a point is. Blue at the root, violet above,
// and a little yellow where it finds sugar.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform float tall = 0.12;
uniform float strength : hint_range(0.0, 1.5) = 1.0;
uniform float spread : hint_range(0.0, 1.0) = 1.0; // How much of the ring has caught.
uniform float turned = 0.0; // Where round the ring it began.
uniform float tongues = 5.0;
uniform float warmth : hint_range(0.0, 1.0) = 0.25;
uniform float seed = 0.0;

varying vec3 at;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 0) + 0.5)), hash(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y),
			mix(mix(hash(floor(i + vec3(0, 0, 1) + 0.5)), hash(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 1) + 0.5)), hash(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX;
	float up = clamp(VERTEX.y / tall, 0.0, 1.0);
	float drift = TIME * 2.2 + seed;
	VERTEX.x += (noise(vec3(drift, up * 2.0, seed)) - 0.5) * 0.35 * tall * up;
	VERTEX.z += (noise(vec3(seed, up * 2.0, drift)) - 0.5) * 0.35 * tall * up;
}

void fragment() {
	float up = clamp(at.y / tall, 0.0, 1.0);
	float way = atan(at.x, at.z);
	vec2 round_it = vec2(cos(way), sin(way)) * tongues * 0.5;
	float time = TIME * 1.6 + seed * 7.0;
	float height = noise(vec3(round_it, time * 0.9)) * 0.75 + noise(vec3(round_it * 2.7, time * 1.7)) * 0.35;
	float lick = noise(vec3(round_it * 2.2, up * 3.2 - time * 2.4));
	// The front runs both ways from where it began.
	float away = abs(mod(way - turned + PI, TAU) - PI) / PI;
	float caught = smoothstep(spread * 1.15, spread * 1.15 - 0.15, away);
	float body = height * strength * caught * 1.25 - up;
	float heat = smoothstep(0.0, 0.45, body - lick * 0.28 * up);
	float edge = heat * (1.0 - smoothstep(0.35, 0.95, heat) * 0.55); // Brighter at its edges, as thin fire is.
	vec3 color = mix(vec3(0.07, 0.24, 1.0), vec3(0.36, 0.24, 0.95), smoothstep(0.1, 0.6, up));
	color = mix(color, vec3(1.0, 0.62, 0.22), warmth * smoothstep(0.3, 0.9, up + lick * 0.35 - 0.15));
	float root = smoothstep(0.1, 0.0, up) * caught * min(strength, 1.0);
	ALBEDO = color * (1.0 + 0.9 * edge) + vec3(0.1, 0.25, 0.4) * root;
	ALPHA = clamp(edge * 0.62 + root * 0.35, 0.0, 0.85); // Laid over, not added, or it is lost against white linen.
}
