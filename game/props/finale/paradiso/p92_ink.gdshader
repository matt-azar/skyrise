shader_type spatial;
// Ink of lapis in the well: nearly black blue, still, with gold dust that turns in it.
#include "res://game/finale/finale_light.gdshaderinc"
#include "p92_heaven.gdshaderinc"

uniform sampler2D waves : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (UV - 0.5) * 8.7;
	float r = length(p);
	if (r > 4.15) {
		discard;
	}
	vec2 slope = (texture(waves, p * 0.11 + TIME * vec2(0.006, 0.004)).xy + texture(waves, p.yx * 0.17 - TIME * vec2(0.005, 0.003)).xy - 1.0) * 0.10;
	float ring = r - fract(TIME * 0.16) * 5.0;
	slope += normalize(p + 0.001) * sin(ring * 14.0) * exp(-ring * ring * 9.0) * 0.05 * (1.0 - fract(TIME * 0.16));
	vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
	vec3 view = normalize(CAMERA_POSITION_WORLD - place);
	vec3 to = reflect(-view, n);
	float edge = 0.05 + 0.95 * pow(abs(1.0 - max(dot(n, view), 0.0)), 5.0);
	float turn = atan(p.y, p.x) + log(max(r + 0.4, 1e-6)) * 2.4 - TIME * 0.05;
	float swirl = texture(waves, vec2(turn / TAU * 3.0, log(max(r + 0.3, 1e-6)) * 0.6)).x;
	float dust = smoothstep(0.52, 0.62, swirl) * smoothstep(4.1, 2.6, r);
	vec3 color = mix(vec3(0.004, 0.010, 0.055), vec3(0.012, 0.038, 0.19), smoothstep(0.3, 0.7, swirl));
	color += vec3(0.85, 0.55, 0.18) * dust * 0.16;
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	EMISSION = color * (finale_sky.rgb + 0.4) + heaven_soft(to) * edge * 0.5 * mix(1.0, 0.55, smoothstep(3.0, 4.1, r));
}
