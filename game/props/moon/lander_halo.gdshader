shader_type spatial;
// The glow of a pad's lamps, never smaller than a few dots on the screen, so that a pad can be
// found from the sky. Each turns brighter in its turn, running around the ring.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.62, 0.25);
uniform float lamps = 1.0;
uniform float least = 0.034; // How wide it stays, for each meter it is away.
uniform float small = 0.0; // 1 where the lamp itself can be seen from close by, so its glow only grows with distance.
uniform float steady = 0.0; // How bright it is between its turns.

varying float power;
varying vec2 spot;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec4 seen = VIEW_MATRIX * vec4(at, 1.0);
	float far = length(seen.xyz);
	float wide = max(mix(0.6, 0.24, small), far * least * mix(1.0, smoothstep(30.0, 160.0, far), small));
	spot = VERTEX.xy * 2.0;
	seen.xy += VERTEX.xy * wide;
	seen.xyz *= 1.0 - min(0.4 / far, 0.5);
	POSITION = PROJECTION_MATRIX * seen;
	float beat = fract(TIME * 0.55 - float(INSTANCE_ID) / 8.0);
	power = max(0.35 + 1.3 * exp(-beat * 5.0), steady) * mix(1.0, smoothstep(14.0, 45.0, far), small);
}

void fragment() {
	float r = length(spot);
	float glow = exp(-r * r * 9.0) * 1.6 + exp(-r * 4.0) * 0.35;
	float shown = glow * power * lamps * smoothstep(1.0, 0.7, r); // The ground is brighter than a lamp, so the glow covers it.
	ALBEDO = mix(tint, vec3(1.0, 0.9, 0.7), smoothstep(0.8, 1.6, shown)) * 1.5;
	ALPHA = clamp(shown, 0.0, 1.0);
}
