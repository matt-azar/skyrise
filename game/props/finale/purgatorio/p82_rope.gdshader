shader_type spatial;
// Rope of three strands. The mesh is only a grid: how far along (UV.x, in meters) and how far round (UV.y).
// Where the rope runs is in a picture with two rows for each rope: places, and a way that is across it.
// It is black and tarry in the knot, and pale and clean where it has been drawn out.
#include "res://game/finale/finale_light.gdshaderinc"
#include "p82_smoke.gdshaderinc"

uniform sampler2D paths : filter_nearest, repeat_disable;
uniform vec3 tar : source_color = vec3(0.085, 0.062, 0.050);
uniform vec3 flax : source_color = vec3(0.84, 0.66, 0.38);
uniform vec2 thick = vec2(0.135, 0.085); // Tarred and clean.
uniform float space = 0.15;
uniform vec2 seen = vec2(1.0);
uniform float golden = 0.0;

instance uniform int rope = 0;
instance uniform float clean = 0.0; // Up to here, in meters from the loose end.
instance uniform float slim = 1.0;

varying vec3 at;
varying vec3 facing;
varying float along;
varying float pale;
varying float around;

vec3 place(float s, int row) {
	int most = textureSize(paths, 0).x - 1;
	float f = clamp(s / space, 0.0, float(most) - 0.001);
	int i = int(f);
	f -= float(i);
	vec3 a = texelFetch(paths, ivec2(max(i - 1, 0), row), 0).xyz;
	vec3 b = texelFetch(paths, ivec2(i, row), 0).xyz;
	vec3 c = texelFetch(paths, ivec2(min(i + 1, most), row), 0).xyz;
	vec3 d = texelFetch(paths, ivec2(min(i + 2, most), row), 0).xyz;
	return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
}

void vertex() {
	along = UV.x;
	pale = smoothstep(clean + 0.15, clean - 0.75, along + 0.12 * sin(UV.y * 12.0 + along * 9.0));
	vec3 here = place(along, rope * 2);
	vec3 way = normalize(place(along + 0.05, rope * 2) - place(along - 0.05, rope * 2) + vec3(0.00001));
	vec3 side = normalize(place(along, rope * 2 + 1) + vec3(0.00001));
	side = normalize(side - way * dot(side, way));
	vec3 up = cross(way, side);
	float a = UV.y * TAU;
	float size = mix(thick.x, thick.y, pale) * slim;
	float lay = a + along * 0.62 / size * 0.8; // Each strand goes round once in about eight widths.
	around = lay * 3.0 / TAU;
	float lobe = abs(sin(lay * 1.5));
	float r = size * (0.72 + 0.28 * sqrt(max(lobe, 0.0)));
	float slope = 0.42 * cos(lay * 1.5) * sign(sin(lay * 1.5)) / max(sqrt(max(lobe, 0.0)), 0.3);
	vec3 out_ = cos(a) * side + sin(a) * up;
	vec3 past = -sin(a) * side + cos(a) * up;
	r *= smoothstep(0.0, 0.03, along) * smoothstep(0.0, 0.03, float(textureSize(paths, 0).x - 1) * space - along) + 0.02;
	at = here + out_ * r;
	facing = normalize(out_ - past * slope * 0.75 - way * slope * 0.3);
	VERTEX = at;
	at = (MODEL_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = facing;
}

void fragment() {
	float strand = abs(fract(around) - 0.5) * 2.0; // 0 on the back of a strand, 1 in the groove.
	float yarn = sin(around * 44.0 + along * 95.0);
	float fibre = sin(around * 173.0 + along * 330.0 + yarn * 2.0) * 0.5 + 0.5;
	vec3 clump = textureLod(smoke_noise, vec3(along * 0.8, around * 0.33, 0.3), 0.0).rgb;
	vec3 n = normalize(facing + 0.16 * yarn * normalize(cross(facing, vec3(0.3, 0.8, 0.2)) + vec3(1e-12)));
	float open = mix(1.0, 0.30, pow(abs(strand), 3.0));
	vec3 clean_color = flax * (0.62 + 0.38 * fibre) * mix(vec3(1.0), vec3(0.82, 0.66, 0.48), clump.g) * (0.86 + 0.14 * yarn);
	vec3 tar_color = tar * (0.6 + 0.9 * clump.r);
	vec3 color = mix(tar_color, clean_color, pale);
	vec3 light = finale_light(at, n, open, seen, 0.25);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 sun = normalize(finale_key_a.w < 0.0 ? finale_key_a.xyz : finale_key_a.xyz - at);
	float gloss = pow(max(dot(n, normalize(view + sun)), 0.0), 60.0) * (1.0 - pale) * (0.4 + clump.r);
	float rim = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	// The heat inside the knot shows between the ropes and through the cracks of the tar.
	vec3 off = at - smoke_base - smoke_knot;
	float deep = exp(-dot(off, off) * 0.55);
	float faces = clamp(dot(n, -normalize(off)) * 0.6 + 0.4, 0.0, 1.0);
	vec3 heat = vec3(1.0, 0.20, 0.035) * smoke_ember * (1.0 - pale) * (deep * faces * 2.4 + exp(-dot(off, off) * 0.22) * faces * 0.30 + smoothstep(0.55, 0.95, clump.b) * deep * 5.0 * pow(abs(strand), 2.0));
	vec4 smoke = smoke_between(CAMERA_POSITION_WORLD, at, smoke_grain(FRAGCOORD.xy));
	float shade = mix(1.0, smoke_shade(at), 0.8);
	ALBEDO = color * smoke.a;
	FOG = smoke_haze(distance(CAMERA_POSITION_WORLD, at), smoke.a);
	ROUGHNESS = mix(0.32, 0.85, pale);
	SPECULAR = mix(0.6, 0.2, pale);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = (color * (light * shade + smoke_lit(at, n, CAMERA_POSITION_WORLD) * open * 1.6 * step(0.001, smoke_thick)) + (finale_sky.rgb * 0.10 * rim + finale_key_a_color.rgb * gloss * 0.35) * shade + heat + flax * pale * golden * (0.25 + 0.75 * fibre)) * smoke.a + smoke.rgb;
}
