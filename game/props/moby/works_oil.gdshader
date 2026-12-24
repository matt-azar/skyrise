shader_type spatial;
// Oil in a try-pot or the cooler: amber where it is clear, with bubbles when it is hot.
render_mode specular_schlick_ggx;

/// 0 is still, 1 is a rolling boil.
uniform float heat = 0.0;
/// 0 is cloudy with raw fat, 1 is clear.
uniform float clear_ = 1.0;

float hash(vec2 at) {
	at = round(at * 64.0) / 64.0; // Or some cards round one corner two ways, and edges show.
	at = fract(at * vec2(123.34, 456.21));
	at += dot(at, at + 45.32);
	return fract(at.x * at.y);
}

varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

// One layer of bubbles that swell and burst. Gives the slope and the brightness of a rim.
vec3 bubbles(vec2 at, float size, float speed, float seed) {
	vec2 cell = floor(at / size);
	vec2 within = fract(at / size) - 0.5;
	float beat = TIME * speed + hash(cell + seed) * 7.0;
	float age = fract(beat);
	float turn = floor(beat);
	vec2 middle = (vec2(hash(cell + turn + seed), hash(cell - turn + seed * 2.0)) - 0.5) * 0.5;
	float grown = 0.24 * smoothstep(0.0, 0.8, age) * step(hash(cell + turn * 3.0 + seed), heat * 0.85);
	vec2 off = within - middle;
	float far = length(off);
	float inside = 1.0 - smoothstep(grown * 0.8, grown + 0.001, far);
	float rim = smoothstep(grown * 0.55, grown * 0.95, far) * inside;
	return vec3(off / max(grown, 0.02) * inside, rim);
}

void fragment() {
	vec3 big = bubbles(place, 0.11, 0.9, 1.0) + bubbles(place.yx + 0.37, 0.06, 1.4, 4.0);
	vec3 small = bubbles(place + 0.7, 0.028, 2.1, 9.0);
	vec2 drift = vec2(sin(place.y * 22.0 + TIME * 1.3) + sin(place.x * 31.0 - TIME * 0.9), cos(place.x * 19.0 + TIME * 1.1)) * (0.02 + 0.05 * heat);
	vec2 slope = big.xy * 0.55 + small.xy * 0.35 + drift;
	NORMAL = normalize((VIEW_MATRIX * vec4(slope.x, 1.0, slope.y, 0.0)).xyz);
	vec3 raw = vec3(0.42, 0.31, 0.16);
	vec3 fine = vec3(0.36, 0.17, 0.035);
	vec3 color = mix(raw, fine, clear_);
	color += vec3(0.42, 0.33, 0.2) * clamp(big.z + small.z * 0.7, 0.0, 1.0) * 0.5;
	ALBEDO = color;
	ROUGHNESS = 0.12;
	SPECULAR = 0.55;
}
