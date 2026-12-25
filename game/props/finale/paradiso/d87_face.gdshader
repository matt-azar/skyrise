shader_type spatial;
// A face below the surface of the shell, as faint as one seen in clear shallow water. It is pressed
// in, not out, but lit as if it stood out: so it turns after whoever walks past.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "d87_pearl.gdshaderinc"

uniform sampler2D faces : hint_default_black, repeat_disable, filter_linear_mipmap_anisotropic; // Normal, height, and where it is.
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0); // Of the sheet: from where, how large.
uniform float depth = 1.6; // How far it is pressed in, in meters.
uniform float presence : hint_range(0.0, 1.0) = 0.7;
uniform float bright = 0.0; // Light of its own, when somebody is before it.
uniform float sunk : hint_range(0.0, 1.0) = 0.0; // Going down through deep water.
uniform float phase = 0.0;
uniform float tilt = 0.0; // How far the head leans to one side.
uniform float haze = 1.6; // How much softer she is seen from far off. When she is bright, less.

varying vec3 p;
varying vec3 at;
varying vec3 wall;
varying vec3 along;
varying float below; // Whether the eye is below the cloud. From the gallery a face would be seen from over its brow.

vec2 lean(vec2 way) {
	return vec2(cos(tilt) * way.x + sin(tilt) * way.y, cos(tilt) * way.y - sin(tilt) * way.x);
}

vec2 on_sheet(vec2 uv) {
	return part.xy + clamp(lean(uv - vec2(0.5, 0.4)) + vec2(0.5, 0.4), 0.002, 0.998) * part.zw;
}

void vertex() {
	vec4 seen = textureLod(faces, on_sheet(UV), 4.0);
	wall = NORMAL;
	along = TANGENT;
	p = VERTEX;
	VERTEX -= NORMAL * (seen.b * depth + sunk * 3.0);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 eye = VIEW_MATRIX * vec4(at, 1.0);
	POSITION = PROJECTION_MATRIX * eye;
	vec4 nearer = PROJECTION_MATRIX * (eye + vec4(0.0, 0.0, min(depth + 1.2 + sunk * 3.0, -eye.z * 0.5), 0.0));
	POSITION.z = nearer.z / nearer.w * POSITION.w; // Drawn over the shell in front of it.
	below = smoothstep(23.0, 18.0, CAMERA_POSITION_WORLD.y - MODEL_MATRIX[3].y);
	if (below <= 0.0) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);
	}
}

void fragment() {
	// The water before it is hardly moving.
	vec2 ripple = vec2(sin(p.y * 1.7 + TIME * 0.5 + phase), cos(p.x * 1.3 + p.z * 1.1 + TIME * 0.4)) * 0.0011 * (1.0 + sunk * 9.0);
	vec2 uv = on_sheet(UV + ripple);
	vec4 seen = texture(faces, uv, haze * (1.0 - smoothstep(0.07, 0.4, bright)));
	float around = textureLod(faces, uv, 5.0).b;
	float hollow = clamp(1.0 - (around - seen.b) * 2.0, 0.72, 1.1);
	vec3 n = normalize(wall);
	vec3 t = normalize(along);
	vec3 b = normalize(cross(n, t) + vec3(1e-12));
	b *= sign(b.y);
	vec2 flat_ = seen.rg * 2.0 - 1.0; // Up is positive here, and down in `lean`.
	flat_ = vec2(cos(tilt) * flat_.x + sin(tilt) * flat_.y, cos(tilt) * flat_.y - sin(tilt) * flat_.x);
	vec3 bent = normalize(t * flat_.x * 0.85 + b * flat_.y * 0.7 + n * sqrt(max(1.0 - dot(flat_, flat_), 0.02)));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float s = pearl_growth(pearl_angle(p), p.y);
	vec3 lines = pearl_lines(p, s);
	float reach = pearl_reach(p);
	vec3 color = pearl(p, at, normalize(mix(n, bent, 0.92)), n, view, clamp(hollow, 0.0, 1.0), reach * hollow, lines, 0.4);
	// Light through the shell from behind, where the face comes nearest to the surface.
	float raised = smoothstep(0.35, 1.0, seen.b);
	color *= mix(vec3(0.5, 0.6, 0.95), vec3(1.34, 1.3, 1.24), clamp(hollow * 0.55 + raised * 0.5, 0.0, 1.0));
	color += vec3(0.95, 0.93, 0.88) * bright * hollow * pow(clamp(dot(bent, normalize(t * 0.5 + b * 0.75 + n * 0.55)), 0.0, 1.0), 1.7) * 1.1;
	// The film hides it from some sides, and drifts.
	float side = smoothstep(0.12, 0.7, dot(n, view));
	float drift = 0.72 + 0.28 * sin(TIME * 0.19 + phase * 2.4 + dot(view, t) * 5.0);
	ALBEDO = color;
	ALPHA = clamp(below * seen.a * min(presence * drift * side + bright * 1.4, 1.0) * (1.0 - sunk * sunk), 0.0, 1.0);
}
