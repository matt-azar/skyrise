shader_type spatial;
// Beads of water that hang in the air. Each shows the place upside down, as drops do.
render_mode unshaded, shadows_disabled, depth_prepass_alpha;
#include "res://game/finale/finale_light.gdshaderinc"

uniform float float_ = 0.12; // How far each goes up and down.
uniform float ring = 0.0; // How much it trembles after a touch.
uniform float glow = 0.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	float own = INSTANCE_CUSTOM.x * 6.2832;
	vec3 middle = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 bob = vec3(sin(TIME * 0.31 + own * 3.0), sin(TIME * 0.47 + own * 5.0) * 1.6, cos(TIME * 0.27 + own * 7.0)) * float_;
	float wave = sin(TIME * 2.3 + own) * 0.035 + ring * 0.22 * sin(TIME * 46.0 + VERTEX.y * 30.0);
	vec3 shape = VERTEX * vec3(1.0 - wave, 1.0 + wave, 1.0 - wave);
	at = (MODEL_MATRIX * vec4(shape, 1.0)).xyz + bob;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}

vec3 round_about(vec3 way) {
	float up = way.y;
	vec3 color = mix(vec3(0.02, 0.045, 0.2), vec3(0.4, 0.45, 0.6), smoothstep(-0.7, 0.3, up));
	return mix(color, vec3(1.0, 1.02, 1.08), smoothstep(0.62, 0.95, up)) * (0.35 + finale_sky.b * 0.9);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 through = refract(-view, n, 0.75);
	through = refract(through, normalize(through - n * 0.75), 1.0);
	vec3 inside = round_about(normalize(vec3(through.x, -through.y * 0.4 + dot(n, vec3(0.0, -1.0, 0.0)) * 0.9, through.z)));
	vec3 way = normalize(finale_key_a.xyz - at);
	float spot = pow(max(dot(n, normalize(view + way)), 0.0), 120.0) * 2.4;
	float back = pow(max(dot(-n, way), 0.0), 3.0) * 0.35; // The light gathered on its far side.
	ALPHA = clamp(0.32 + edge * 0.9 + spot + back + ring * 0.4 + glow, 0.0, 1.0);
	ALBEDO = mix(inside, round_about(reflect(-view, n)) * 1.2, 0.12 + edge * 0.8) + vec3(spot + back) + vec3(0.9, 0.95, 1.0) * (ring + glow) * (0.2 + edge);
}
