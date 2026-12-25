shader_type spatial;
// The sullen, seen through the water: pale where they are near its surface, gone a hand's breadth deeper. They come
// up to one who stands still. Drawn after the water, which leaves no depth behind.
render_mode unshaded, cull_back, depth_draw_always, fog_disabled, shadows_disabled;
#include "b14_air.gdshaderinc"

uniform vec3 color : source_color = vec3(0.60, 0.60, 0.48);
uniform float calm = 0.0;
uniform vec3 head = vec3(0.0); // Only the face comes near enough to be seen.
varying float from_face;

varying vec3 at;
varying vec3 facing;

void vertex() {
	float turn = INSTANCE_CUSTOM.r;
	from_face = distance(VERTEX, head);
	float comes = smoothstep(turn * 0.75, turn * 0.75 + 0.25, calm);
	float sways = sin(TIME * 0.35 + turn * 40.0);
	VERTEX.y += mix(-0.62, -0.055, comes) + sways * 0.018;
	VERTEX.x += sin(TIME * 0.27 + turn * 20.0 + VERTEX.z * 1.3) * 0.03;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float deep = base - at.y;
	if (deep < -0.16) {
		discard;
	}
	float out_ = smoothstep(0.004, -0.01, deep);
	deep = max(deep, 0.0);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float path = deep / max(view.y, 0.12);
	float through = exp(-path * 13.0);
	float clear_ = 1.0 - pow(1.0 - clamp(view.y, 0.0, 1.0), 3.4);
	float wave = 0.8 + 0.4 * b14_cloud(at.xz * 3.0 + TIME * 0.2);
	vec3 n = normalize(facing);
	vec3 light = finale_sky.rgb * 0.9 * (0.4 + 0.6 * n.y) + finale_key(finale_key_a, finale_key_a_color.rgb, at, n, 0.3) * 0.085 + b14_flames(at, n, 0.8, 0.3) * 0.12;
	light *= mix(0.45, 1.25, smoothstep(0.45, 0.12, from_face));
	ALBEDO = b14_veil(color * light * wave * COLOR.r * COLOR.r * vec3(0.66, 0.66, 0.58), CAMERA_POSITION_WORLD, at);
	through *= mix(0.0, 1.0, smoothstep(0.62, 0.17, from_face + 0.10 * (b14_cloud(at.xz * 6.0) - 0.5)));
	ALPHA = clamp(through * mix(clear_ * 1.25, 1.0, out_), 0.0, 1.0);
}
