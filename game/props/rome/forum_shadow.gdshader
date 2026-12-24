shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
// The shadow of somebody who isn't there, on a card lying on the ground. The feet are at
// UV.y = 1 and the head toward 0. INSTANCE_CUSTOM.x is who they are.

uniform float strength = 0.0; // How dark they are.
uniform float clock = 0.0; // Runs faster the more they stir.
uniform float unrest = 0.1; // 0 stands still, 1 is a riot.
uniform float raised = 0.0; // How many have their arms up.
uniform float lean = 0.0; // Toward the feet or away, when they press in or walk.
uniform float walking = 0.0;

varying float who;

void vertex() {
	who = INSTANCE_CUSTOM.x;
}

float limb(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a, ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r;
}

float wave(float x) {
	return sin(x) * 0.6 + sin(x * 1.9 + 1.3) * 0.4;
}

void fragment() {
	float seed = who * 61.7;
	float t = clock * (0.85 + 0.3 * fract(who * 9.1)) + seed;
	vec2 p = vec2((UV.x - 0.5) * 1.5, (1.0 - UV.y) * 2.3);
	float up = p.y;
	p.x += wave(t) * mix(0.02, 0.2, unrest) * up * 0.6;
	p.y -= abs(sin(t * 1.6)) * 0.12 * unrest * unrest;
	float tall = 0.86 + fract(who * 7.3) * 0.16;
	p /= tall;
	float stride = sin(TIME * 5.6 + seed) * 0.17 * walking;
	float d = min(limb(p, vec2(-0.09 - stride, 0.0), vec2(-0.06, 0.85), 0.055), limb(p, vec2(0.09 + stride, 0.0), vec2(0.06, 0.85), 0.055));
	// A tunic, or a gown to the ground.
	float hem = fract(who * 13.1) > 0.5 ? 0.12 : 0.6;
	float half_width = mix(0.24, 0.17, clamp((p.y - hem) / (1.45 - hem), 0.0, 1.0));
	d = min(d, max(abs(p.x) - half_width, max(hem - p.y, p.y - 1.42)));
	d = min(d, limb(p, vec2(-0.13, 1.42), vec2(0.13, 1.42), 0.06));
	d = min(d, limb(p, vec2(0.0, 1.42), vec2(0.0, 1.55), 0.05));
	d = min(d, length((p - vec2(0.0, 1.68)) * vec2(1.15, 0.92)) - 0.115);
	float arms = smoothstep(fract(who * 3.7) * 0.9, fract(who * 3.7) * 0.9 + 0.12, raised);
	vec2 elbow = mix(vec2(0.25, 1.12), vec2(0.27, 1.62), arms);
	vec2 hand = mix(vec2(0.24, 0.82), vec2(0.2 + 0.08 * wave(t * 1.7), 2.06), arms);
	d = min(d, min(limb(p, vec2(0.17, 1.4), elbow, 0.045), limb(p, elbow, hand, 0.038)));
	if (fract(who * 5.9) > 0.45) {
		elbow.x *= -1.0;
		hand.x *= -1.0;
	}
	d = min(d, min(limb(p, vec2(-0.17, 1.4), vec2(-0.25, 1.12), 0.045), limb(p, vec2(-0.25, 1.12), vec2(-0.22, 0.82), 0.038)));
	if (elbow.x < 0.0) {
		d = min(d, min(limb(p, vec2(-0.17, 1.4), elbow, 0.045), limb(p, elbow, hand, 0.038)));
	}
	float soft = 0.012 + up * 0.03; // Shadows blur away from the feet.
	ALBEDO = vec3(0.006, 0.007, 0.012);
	ALPHA = smoothstep(soft, -soft, d) * strength * (1.0 - up * 0.16);
}
