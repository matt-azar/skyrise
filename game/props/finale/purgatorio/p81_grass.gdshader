shader_type spatial;
// Thin dry grass on the bare terrace, bent by the wind from the sea. UV.x is a tone, UV.y the height.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/finale_detail.gdshaderinc"

uniform float sunlit = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = 0.5 + 0.5 * sin(at.x * 0.7 - at.z * 0.4 + TIME * 1.6) + 0.3 * sin(at.z * 2.3 + TIME * 4.1);
	vec3 blow = vec3(-0.05, -0.012, 0.028) * gust * UV.y * UV.y;
	// The tufts are only turned and scaled, so this is what the inverse would give.
	VERTEX += (blow * mat3(MODEL_MATRIX)) / dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz);
	if (finale_detail < 0.25) {
		// On Low one tuft after another shrinks away with the distance.
		vec3 root = MODEL_MATRIX[3].xyz;
		float each = fract(sin(dot(root.xz, vec2(12.99, 78.23))) * 43758.55);
		VERTEX *= clamp((mix(7.0, 17.0, each) - distance(CAMERA_POSITION_WORLD, root)) / 3.0, 0.0, 1.0);
	}
}

void fragment() {
	vec3 color = mix(vec3(0.20, 0.23, 0.17), vec3(0.36, 0.36, 0.22), UV.x);
	color = mix(color, mix(vec3(0.34, 0.33, 0.12), vec3(0.72, 0.56, 0.26), UV.x), sunlit * 0.8);
	color *= mix(0.3, 0.8, UV.y);
	ALBEDO = color;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	vec3 thin = finale_key_a_color.rgb * pow(max(dot(normalize(at - CAMERA_POSITION_WORLD), normalize(finale_key_a.xyz)), 0.0), 3.0) * UV.y;
	EMISSION = color * (finale_light(at, vec3(0.0, 1.0, 0.0), 0.9, vec2(1.0), 0.6) + thin * 0.3);
}
