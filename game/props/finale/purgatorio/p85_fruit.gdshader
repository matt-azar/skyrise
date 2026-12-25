shader_type spatial;
// Fruit: a skin with a blush where the sun has been, a bloom of dust on it, and light in its flesh.
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"

uniform vec3 skin : source_color = vec3(0.72, 0.62, 0.14);
uniform vec3 blush : source_color = vec3(0.62, 0.07, 0.03);
uniform vec3 stem : source_color = vec3(0.16, 0.10, 0.05);
uniform float streaks = 1.0;
uniform float pores = 0.0;
uniform float gloss = 0.6;
uniform float gold = 0.0; // The fruit of Dante's tree shines a little by itself.
uniform float grow = 9.0;
uniform float larger = 1.0;
uniform float bare = 0.0;
uniform bool alone = false; // One by itself has no numbers of its own.

varying vec3 at;
varying vec3 facing;
varying vec3 own;
varying float tone;
varying float sun;

void vertex() {
	float size = alone ? 1.0 : smoothstep(0.0, 0.05, grow - INSTANCE_CUSTOM.w) * step(bare, INSTANCE_CUSTOM.z);
	tone = alone ? 0.8 : INSTANCE_CUSTOM.z;
	own = normalize(VERTEX);
	VERTEX *= size * larger;
	if (!alone) {
		float hangs = clamp(0.62 - VERTEX.y / max(larger, 0.01) * 10.0, 0.0, 1.0); // It swings by its stalk, which holds still.
		VERTEX.x += sin(TIME * 1.1 + INSTANCE_CUSTOM.x * 6.28) * 0.012 * hangs;
		VERTEX.z += sin(TIME * 0.9 + INSTANCE_CUSTOM.x * 12.0) * 0.012 * hangs;
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	sun = sunlight(at, 0.16, 0);
}

void fragment() {
	vec3 n = normalize(facing);
	float a = UV.x * 6.28318;
	float side = 0.5 + 0.5 * dot(normalize(vec3(own.x, 0.0, own.z) + 0.001), normalize(vec3(-0.7, 0.0, 0.6)));
	float lines = sin(a * 23.0 + sin(own.y * 5.0) * 2.0) * 0.5 + sin(a * 41.0 + own.y * 3.0) * 0.5;
	float red = smoothstep(0.15, 0.8, side * 0.55 + tone * 0.55 + lines * 0.13 * streaks + own.y * 0.12);
	vec3 color = mix(skin * mix(0.85, 1.12, tone), blush, red);
	color = mix(color, skin * 0.9, smoothstep(0.80, 0.98, abs(own.y)) * 0.6);
	float dots = fract(sin(dot(floor(vec2(a * 9.0, own.y * 26.0)), vec2(12.9, 78.2))) * 43758.5);
	color *= 1.0 + step(0.93, dots) * 0.18 * streaks;
	n = normalize(n + (vec3(dots, fract(dots * 7.0), fract(dots * 13.0)) - 0.5) * pores);
	color = mix(stem, color, smoothstep(0.1, 0.9, COLOR.g));
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float onto = dot(n, sun_way);
	vec3 light = mix(finale_ground.rgb, finale_sky.rgb, n.y * 0.5 + 0.5) * 0.9;
	light += finale_key_a_color.rgb * sun * (max(onto, 0.0) + vec3(1.0, 0.4, 0.12) * smoothstep(-0.5, 0.1, onto) * 0.13);
	light += finale_key_b_color.rgb * max(dot(n, finale_key_b.xyz), 0.0);
	float glint = pow(max(dot(n, normalize(view + sun_way)), 0.0), 60.0) * gloss * COLOR.g;
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	ALBEDO = color;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.4;
	EMISSION = color * light + finale_key_a_color.rgb * sun * (glint + edge * 0.08) + finale_sky.rgb * edge * 0.25 * gloss
			+ color * vec3(1.0, 0.6, 0.2) * gold * (0.5 + 0.5 * edge);
}
