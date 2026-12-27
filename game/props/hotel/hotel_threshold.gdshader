shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never, shadows_disabled;
// What comes out under a door: daylight or mist. UV.y runs away from the door.

uniform bool misty = false;
uniform float strength = 1.0;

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

void fragment() {
	float sides = smoothstep(0.5, misty ? 0.15 : 0.44 - UV.y * 0.25, abs(UV.x - 0.5));
	if (misty) {
		float puff = soft_noise(vec2(UV.x * 5.0 + TIME * 0.05, UV.y * 3.0 - TIME * 0.22)) * 0.6 + soft_noise(vec2(UV.x * 11.0, UV.y * 7.0 - TIME * 0.4)) * 0.4;
		ALBEDO = vec3(0.34, 0.42, 0.46);
		ALPHA = smoothstep(0.3, 0.85, puff + 0.25 - UV.y * 0.5) * sides * smoothstep(1.0, 0.4, UV.y) * 0.26 * strength;
	} else {
		ALBEDO = vec3(1.7, 1.05, 0.45);
		ALPHA = sides * pow(1.0 - UV.y, 2.6) * 0.7 * strength;
	}
}
