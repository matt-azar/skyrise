shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Light in the air, for a cone one metre long, or its pool on the floor.
uniform vec3 color : source_color = vec3(1.0, 0.8, 0.5);
uniform float power = 0.0;
uniform bool pool = false;
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (pool) {
		float away = length(UV - 0.5) * 2.0;
		ALBEDO = color * power * 0.5 * (1.0 - smoothstep(0.55, 1.0, away));
	} else {
		float edge = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);
		float smoke = 0.75 + 0.25 * sin(place.x * 2.1 + place.y * 3.3 - TIME * 0.5) * sin(place.z * 2.7 + TIME * 0.37);
		float near = smoothstep(0.3, 2.0, length(place - CAMERA_POSITION_WORLD));
		ALBEDO = color * power * edge * smoke * near * mix(0.34, 0.05, UV.y * 2.0);
	}
}
