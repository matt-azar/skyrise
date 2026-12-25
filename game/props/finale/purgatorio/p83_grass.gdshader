shader_type spatial;
// Grass, thyme and small flowers, bent by the wind. INSTANCE_CUSTOM is how open the place is, how much of the
// sun and the moon reaches it, and a number of its own.
render_mode cull_disabled, shadows_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p83_light.gdshaderinc"
#include "p83_wind.gdshaderinc"

uniform vec3 root : source_color = vec3(0.07, 0.10, 0.04);
uniform vec3 tip : source_color = vec3(0.42, 0.47, 0.20);
uniform vec3 bloom : source_color = vec3(0.9, 0.9, 0.9);

varying vec3 at;
varying float up;
varying flat vec4 given;

void vertex() {
	given = INSTANCE_CUSTOM;
	up = UV.y;
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 body = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = p83_gust(base) * up * up * 0.16;
	body += p83_wind_way(base) * bend + vec3(0.0, -bend * 0.35, 0.0);
	at = body;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(body, 1.0)).xyz;
}

void fragment() {
	bool flower = COLOR.r < 0.5;
	vec3 color = flower ? bloom * mix(0.8, 1.1, given.w) : mix(root, tip * mix(vec3(0.75, 0.9, 0.8), vec3(1.25, 1.1, 0.9), given.w), up);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec2 seen = vec2(given.y * p83_bars(at), given.z);
	vec3 light = finale_light(at, normalize(vec3(0.0, 1.0, 0.0) + view * 0.3), mix(0.55, 1.0, up) * given.x, seen, 0.5);
	float through = pow(max(dot(-view, finale_key_a.xyz), 0.0), 4.0) * seen.x * up;
	ALBEDO = color;
	EMISSION = color * (light + finale_key_a_color.rgb * through * 0.8);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.85;
	SPECULAR = 0.1;
}
