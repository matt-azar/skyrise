shader_type spatial;
// Copper and gold, engraved, with verdigris in the hollows. The points' colors: red how open,
// green gold (1) or copper (0), blue where barbs are engraved, alpha verdigris.
render_mode ambient_light_disabled, cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/props/finale/paradiso/d89_air.gdshaderinc"

uniform vec3 copper : source_color = vec3(0.90, 0.42, 0.26);
uniform vec3 gold : source_color = vec3(1.0, 0.72, 0.32);
uniform vec3 patina : source_color = vec3(0.24, 0.56, 0.50);
uniform float barbs = 34.0; // For each meter.
uniform float shine = 1.0;
uniform vec3 lit : source_color = vec3(0.0); // Its own light, for a moment.
uniform float lit_much = 0.0;

varying vec3 at;
varying vec3 facing;
varying vec3 own;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	own = VERTEX;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	float cloud = dot(grain3(own * 0.9, w), vec3(0.333));
	float fine = finale_detail < 0.25 ? cloud : dot(grain3(own.zxy * 4.3, w.zxy), vec3(0.333));
	// Barbs run back from the rachis of each feather.
	float lines = UV.y * barbs - abs(UV.x) * barbs * 0.13;
	float sharp = clamp(1.5 - fwidth(lines) * 2.0, 0.0, 1.0);
	float barb = (abs(fract(lines) - 0.5) * 2.0);
	float quill = smoothstep(0.10, 0.06, abs(UV.x));
	float groove = COLOR.b * sharp * (1.0 - quill);
	n = normalize(n + (fine - 0.5) * 0.10 + dFdx(cloud) * 0.0 + COLOR.b * sharp * vec3(0.0, (barb - 0.5) * 0.35, 0.0));
	float green = smoothstep(0.35, 0.75, COLOR.a * 0.9 + (fine - 0.5) * 0.7 + (1.0 - COLOR.r) * 0.35 - 0.12);
	float golden = max(COLOR.g, quill * COLOR.b);
	vec3 metal = mix(copper, gold, golden) * mix(0.70, 1.12, smoothstep(0.35, 0.65, cloud * 0.6 + fine * 0.4));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 mirrored = surroundings(reflect(-view, n));
	vec3 light = finale_light(at, n, COLOR.r, vec2(1.0), 0.25);
	vec3 way = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - at);
	float spot = pow(max(dot(n, normalize(view + way)), 0.0), 70.0);
	float open = COLOR.r * mix(1.0, 0.55 + 0.45 * smoothstep(0.1, 0.5, barb), groove);
	vec3 color = metal * (mirrored * 0.62 * shine + light * 0.42) * mix(0.25, 1.0, open) + metal * finale_key_a_color.rgb * spot * 0.8 * open;
	color = mix(color, patina * light * mix(0.5, 1.0, open), green * 0.85);
	color = mix(vec3(0.10, 0.03, 0.12) * dot(color, vec3(0.5)), color, smoothstep(0.0, 0.5, open));
	color += metal * waves_at(length(at.xz)) * 0.55 * open;
	ALBEDO = metal * 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.32 + green * 0.5;
	METALLIC = 0.8 * (1.0 - green);
	EMISSION = color + lit * lit_much * (0.35 + 0.65 * pow(abs(1.0 - abs(dot(n, view))), 2.0));
}
