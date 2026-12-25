shader_type spatial;
// The souls in their rings. Like finale_soul.gdshader, but each finds its own place.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://game/props/finale/paradiso/d89_dance.gdshaderinc"

uniform float energy = 1.5;
uniform float least = 0.0036;

varying vec4 tone;
varying float phase;

void vertex() {
	int ring = int(INSTANCE_CUSTOM.x + 0.5);
	vec3 own = vec3(INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w, fract(INSTANCE_CUSTOM.z * 7.3)) * 2.0 - 1.0;
	phase = INSTANCE_CUSTOM.w * TURN;
	vec3 at = (MODEL_MATRIX * vec4(soul_at(ring, INSTANCE_CUSTOM.y, 0.0, own), 1.0)).xyz;
	at += sin(TIME * vec3(0.43, 0.61, 0.37) + phase * vec3(3.0, 5.0, 7.0)) * 0.08;
	tone = ring_color[ring];
	tone.a *= 1.0 + ring_state[ring].z * 1.1;
	float far = distance(at, CAMERA_POSITION_WORLD);
	float size = max((0.34 + 0.30 * INSTANCE_CUSTOM.z * INSTANCE_CUSTOM.z) * mix(1.0, 0.78, ring_state[ring].y), far * least) * (1.0 + 0.07 * sin(TIME * 2.3 + phase * 9.0) + 0.35 * ring_state[ring].z);
	tone.a *= smoothstep(0.4, 1.6, far);
	VERTEX = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) + TIME * 0.06 + phase;
	float ends = smoothstep(1.0, 0.5, r);
	float middle = exp(-r * r * 170.0) * 5.5;
	float halo = exp(-r * 4.6) * 0.85;
	float fine = pow(abs(cos(a * 4.0)), 40.0) * exp(-r * 4.0) * smoothstep(0.02, 0.12, r) * 0.55;
	float hoop = exp(-pow(abs((r - 0.40) * 40.0), 2.0)) * 0.05;
	ALBEDO = (tone.rgb * (halo + fine + hoop) + mix(tone.rgb, vec3(1.0), 0.7) * middle) * ends * energy * tone.a;
}
