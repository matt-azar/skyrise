shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Night air and a few moths in the light between the booth and the screen.

uniform float strength = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 along = vec3(0.0, 0.0, -1.0); // From the lens to the screen, in the world
varying vec3 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float smoke = 0.7 + 0.3 * sin(place.x * 1.3 + place.y * 2.1 + TIME * 0.21) * sin(place.z * 0.7 - TIME * 0.13 + place.y);
	// It shows best when you look back at the booth.
	vec3 looking = place - CAMERA_POSITION_WORLD;
	float toward = mix(0.12, 1.0, smoothstep(-0.9, 0.9, dot(normalize(looking), -along)));
	float near = smoothstep(0.2, 4.0, length(looking));
	ALBEDO = mix(vec3(0.9, 0.95, 1.0), tint, 0.5) * smoke * strength * toward * near * (0.007 + 0.09 * pow(1.0 - UV.x, 4.0));
}
