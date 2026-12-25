shader_type spatial;
// The ladder high up, where gold turns to light and then to nothing.
render_mode unshaded, cull_back, shadows_disabled, depth_draw_always;
#include "d93_light.gdshaderinc"

uniform sampler2DArray strips : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float frieze = -1.0;

varying vec3 own;
varying vec3 own_facing;
varying vec3 turned;
varying vec3 at;
varying vec3 facing;
varying float up;

void vertex() {
	own = VERTEX;
	own_facing = NORMAL;
	turned = normalize(mat3(MODEL_MATRIX) * vec3(1.0, 0.0, 0.0));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	up = at.y - NODE_POSITION_WORLD.y;
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	float open = COLOR.r;
	if (frieze >= 0.0) {
		vec4 cut = d93_climbing(strips, frieze, own, own_facing, 2.52);
		n = normalize(n + d93_turned(d93_leaning(own_facing, cut.xy), turned));
		open *= cut.z;
	}
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float thin = smoothstep(26.0, 105.0, up);
	float rim = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 2.0);
	vec3 gold = D93_GOLD * (d93_mirror(reflect(-view, n), 0.3) * 0.75 + finale_sky.rgb * 0.35 + 0.8 * clamp(dot(n, normalize(vec3(-0.52, 0.62, -0.70))), 0.0, 1.0));
	ALBEDO = mix(gold * open, vec3(1.5, 1.32, 0.98), thin * 0.8 + rim * thin * 0.4);
	ALPHA = mix(1.0, 0.34 + rim * 0.4, thin) * smoothstep(148.0, 84.0, up) * smoothstep(0.35, 1.4, distance(at, CAMERA_POSITION_WORLD));
	ALPHA *= 2.0 - ALPHA; // As if its far side were seen through its near side.
	if (ALPHA < 0.02) {
		discard; // It writes its depth.
	}
}
