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

varying vec3 p;
varying vec3 at;
varying vec3 wall;
varying vec3 along;

void vertex() {
	vec4 seen = textureLod(faces, part.xy + UV * part.zw, 1.0);
	wall = NORMAL;
	along = TANGENT;
	p = VERTEX;
	VERTEX -= NORMAL * (seen.b * depth + sunk * 3.0);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 eye = VIEW_MATRIX * vec4(at, 1.0);
	POSITION = PROJECTION_MATRIX * eye;
	vec4 nearer = PROJECTION_MATRIX * (eye + vec4(0.0, 0.0, min(depth + 1.2 + sunk * 3.0, -eye.z * 0.5), 0.0));
	POSITION.z = nearer.z / nearer.w * POSITION.w; // Drawn over the shell in front of it.
}

void fragment() {
	// The water before it is hardly moving.
	vec2 ripple = vec2(sin(p.y * 1.7 + TIME * 0.5 + phase), cos(p.x * 1.3 + p.z * 1.1 + TIME * 0.4)) * 0.0011 * (1.0 + sunk * 9.0);
	vec2 uv = part.xy + clamp(UV + ripple, 0.002, 0.998) * part.zw;
	vec4 seen = texture(faces, uv);
	float around = textureLod(faces, uv, 5.0).b;
	float hollow = clamp(1.0 - (around - seen.b) * 3.6, 0.5, 1.1);
	vec3 n = normalize(wall);
	vec3 t = normalize(along);
	vec3 b = normalize(cross(n, t));
	b *= sign(b.y);
	vec2 flat_ = seen.rg * 2.0 - 1.0;
	vec3 bent = normalize(t * flat_.x * 0.85 + b * flat_.y * 0.7 + n * sqrt(max(1.0 - dot(flat_, flat_), 0.02)));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float s = pearl_growth(pearl_angle(p), p.y);
	vec3 lines = pearl_lines(p, s);
	float reach = pearl_reach(p);
	vec3 color = pearl(p, at, normalize(mix(n, bent, 0.92)), n, view, clamp(hollow, 0.0, 1.0), reach * hollow, lines, 0.4);
	// Light through the shell from behind, where the face comes nearest to the surface.
	float raised = smoothstep(0.35, 1.0, seen.b);
	color *= mix(vec3(0.5, 0.6, 0.95), vec3(1.34, 1.3, 1.24), clamp(hollow * 0.55 + raised * 0.5, 0.0, 1.0));
	color += vec3(0.95, 0.93, 0.88) * bright * (0.25 + 0.75 * raised) * hollow * (0.35 + 0.65 * clamp(bent.y * 0.6 + 0.5, 0.0, 1.0));
	// The film hides it from some sides, and drifts.
	float side = smoothstep(0.12, 0.7, dot(n, view));
	float drift = 0.72 + 0.28 * sin(TIME * 0.19 + phase * 2.4 + dot(view, t) * 5.0);
	ALBEDO = color;
	ALPHA = clamp(seen.a * min(presence * drift * side + bright * 1.4, 1.0) * (1.0 - sunk * sunk), 0.0, 1.0);
}
