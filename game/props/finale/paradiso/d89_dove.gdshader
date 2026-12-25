shader_type spatial;
// A dove of white alabaster. Every feather has a gilded edge, and the neck shines in colors.
// The points' colors: red how open, green the second color, blue 1 on a feather and 0 on the body.
// On a feather UV is across (-1 to 1) and along in meters, and alpha half its width, up to 2 cm.
// On the body UV is round from the back to the belly and along the spine, and alpha where it shines.
render_mode ambient_light_disabled, cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/props/finale/paradiso/d89_air.gdshaderinc"

uniform vec3 stone : source_color = vec3(1.0, 0.93, 0.88);
uniform vec3 second : source_color = vec3(0.80, 0.33, 0.26);
uniform vec3 leaf : source_color = vec3(1.0, 0.70, 0.30);

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

float line(float x, float half_wide) {
	float s = max(fwidth(x), 0.00005);
	return smoothstep(half_wide + s, half_wide - s, abs(x)) * clamp(half_wide * 2.5 / s, 0.0, 1.0);
}

void fragment() {
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float feather = step(0.5, COLOR.b);
	float open = COLOR.r;
	vec3 color = mix(stone, second, COLOR.g);
	float gilt = 0.0;
	float shines = 0.0;
	if (feather > 0.5) {
		float edge = (1.0 - abs(UV.x)) * COLOR.a * 0.02;
		gilt = line(edge, 0.0008);
		gilt = max(gilt, line(UV.x * 0.01, 0.0003) * 0.7);
		// Barbs run back from the rib.
		float barb = UV.y * 620.0 - abs(UV.x) * 5.0;
		float sharp = clamp(1.3 - fwidth(barb) * 1.6, 0.0, 1.0);
		float groove = abs(fract(barb) - 0.5) * 2.0;
		color *= 1.0 - 0.16 * groove * sharp;
		open *= mix(0.72, 1.0, smoothstep(0.0, 0.004, edge));
	} else {
		// Small feathers like scales, each row between those of the row before it.
		float row = UV.y / 0.0105;
		float number = floor(row);
		float round_ = UV.x / 3.14159 * 9.0 + 0.5 * mod(number, 2.0);
		vec2 p = vec2(fract(round_) - 0.5, fract(row));
		float bow = p.y - 1.0 + 1.6 * p.x * p.x;
		if (bow < -0.6) bow += 1.0;
		float soft = fwidth(row);
		float seen = clamp(1.4 - soft * 3.5, 0.0, 1.0) * smoothstep(0.255, 0.20, UV.y);
		float rim = smoothstep(0.10 + soft, 0.02, abs(bow));
		color *= 1.0 - 0.10 * seen * smoothstep(-0.5, 0.0, bow);
		gilt = rim * seen * 0.42;
		shines = COLOR.a;
	}
	vec3 light = finale_light(at, n, sqrt(max(open, 0.0)), vec2(open), 0.4);
	light *= mix(vec3(0.50, 0.32, 0.70), vec3(1.0), smoothstep(0.3, 0.95, open));
	vec3 mirrored = surroundings(reflect(-view, n));
	float rim_light = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	float turn = dot(n, view) * 1.6 + UV.y * 9.0;
	vec3 pearl = 0.5 + 0.5 * cos(6.2831 * (turn + vec3(0.0, 0.33, 0.62)));
	color = mix(color, color * mix(vec3(0.75), pearl * vec3(1.1, 0.8, 1.0) + 0.25, 0.85), shines * 0.42);
	vec3 way = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - at);
	float spot = pow(max(dot(n, normalize(view + way)), 0.0), 50.0);
	vec3 body = color * light * 0.92 + color * color * 0.07 + mirrored * (0.04 + 0.26 * rim_light) * open + finale_key_a_color.rgb * spot * 0.16 * open;
	vec3 metal = leaf * (mirrored * 0.6 + light * 0.5) * mix(0.45, 1.0, open);
	ALBEDO = mix(color * 0.4, leaf * 0.3, gilt);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.4;
	METALLIC = gilt * 0.7;
	SPECULAR = 0.35;
	EMISSION = mix(body, metal, gilt) + waves_at(length(at.xz)) * (color * 0.5 + gilt * 0.5) * open;
}
