shader_type spatial;
// Petals that leave the turf and go up, round and round, to the opening.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"

uniform float speed = 0.021;
uniform float top = 39.0; // How far up they go.
uniform float size = 1.3; // The least.

varying vec3 at;
varying float shown;
varying vec3 tint;

void vertex() {
	// Where it starts is the instance's place. Its own chances are in INSTANCE_CUSTOM.
	vec3 start = MODEL_MATRIX[3].xyz;
	vec3 floor_ = NODE_POSITION_WORLD;
	float u = fract(TIME * speed * mix(0.8, 1.3, INSTANCE_CUSTOM.y) + INSTANCE_CUSTOM.x);
	float rise = u * u * 0.55 + u * 0.45;
	float y = mix(start.y, floor_.y + top, rise);
	float local = y - floor_.y;
	vec3 middle = vec3(floor_.x, y, floor_.z + 15.0 + 0.25 * local);
	vec3 off = start - vec3(middle.x, start.y, floor_.z + 15.0);
	float r0 = length(off.xz);
	float angle = atan(off.x, off.z) + smoothstep(0.02, 1.0, u) * mix(2.5, 6.0, INSTANCE_CUSTOM.z);
	float r = mix(r0, mix(1.5, 5.5, INSTANCE_CUSTOM.w), smoothstep(0.03, 0.55, u));
	at = middle + vec3(sin(angle), 0.0, cos(angle)) * r;
	at += sin(TIME * vec3(0.9, 0.7, 0.8) + INSTANCE_CUSTOM.xyz * 40.0) * 0.18 * smoothstep(0.0, 0.05, u);
	float spin = TIME * mix(0.6, 1.8, INSTANCE_CUSTOM.y) + INSTANCE_CUSTOM.z * 20.0;
	vec3 v = VERTEX;
	v.xy = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * v.xy;
	v.yz = mat2(vec2(cos(spin * 0.7), sin(spin * 0.7)), vec2(-sin(spin * 0.7), cos(spin * 0.7))) * v.yz;
	float far = distance(at, CAMERA_POSITION_WORLD);
	at += v * smoothstep(0.4, 2.2, far) * max(size, far * 0.11) * smoothstep(0.0, 0.03, u) * smoothstep(1.0, 0.9, u);
	shown = 1.0;
	tint = COLOR.rgb;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}

void fragment() {
	ALBEDO = tint * (finale_light(at, vec3(0.0, 1.0, 0.0), 1.0, vec2(1.0), 0.8) * 0.7 + 0.12);
}
