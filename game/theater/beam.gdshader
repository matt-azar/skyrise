shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Dust turning in the light between the projector and the screen.

uniform float strength = 0.0;
uniform vec3 along = vec3(0.0, 0.0, -1.0); // From the lens to the screen, in the world.
varying vec3 place;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	float low = mix(mix(hash(i), hash(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 0) + 0.5)), hash(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y);
	float high = mix(mix(hash(floor(i + vec3(0, 0, 1) + 0.5)), hash(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(hash(floor(i + vec3(0, 1, 1) + 0.5)), hash(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float smoke = 0.35 + 0.65 * noise(place * 1.7 + vec3(0.0, TIME * 0.12, TIME * 0.05)) * noise(place * 5.0 - vec3(TIME * 0.1));
	// Dust throws most light onward, so the beam shows best when you look back at it.
	vec3 looking = place - CAMERA_POSITION_WORLD;
	float toward = mix(0.07, 1.0, smoothstep(-0.9, 0.9, dot(normalize(looking), -along)));
	float near = smoothstep(0.1, 3.0, length(looking));
	ALBEDO = vec3(1.0, 0.95, 0.84) * smoke * strength * toward * near * (0.012 + 0.10 * pow(1.0 - UV.x, 3.0));
}
