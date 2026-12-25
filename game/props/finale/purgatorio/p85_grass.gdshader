shader_type spatial;
// Blades of grass and small flowers, which let the evening sun through. Red in the points' colors is how
// far up the blade, green 1 a petal. INSTANCE_CUSTOM: openness, tone or kind of flower, sway, turn.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"

uniform vec3 root : source_color = vec3(0.10, 0.13, 0.035);
uniform vec3 tip : source_color = vec3(0.42, 0.46, 0.13);
uniform vec3 dry : source_color = vec3(0.72, 0.60, 0.26);
uniform bool flowers = false;
uniform vec3 petals[4] : source_color;
uniform float ends = 18.0; // Where it stops, sinking into the ground first.

varying vec3 at;
varying vec3 tone;
varying float petal;
varying float up;
varying float seen;

void vertex() {
	up = COLOR.r;
	petal = COLOR.g;
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float far = distance(base, CAMERA_POSITION_WORLD);
	VERTEX.y -= smoothstep(ends * 0.75, ends, far) * 0.3;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float swell = sin(TIME * 0.55 + base.x * 0.16 + base.z * 0.21) * 0.5 + 0.5;
	vec3 blow = vec3(0.6, 0.0, -0.5) * (sin(TIME * 1.2 + base.x * 0.8 + base.z * 0.5) * 0.05 + sin(TIME * 3.7 + INSTANCE_CUSTOM.z * 6.28) * 0.02 * (0.4 + swell) + swell * 0.05);
	at += blow * up * up;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	if (flowers) {
		int kind = int(clamp(INSTANCE_CUSTOM.y, 0.0, 3.0) + 0.5);
		tone = petal > 0.75 ? petals[kind] : petal > 0.25 ? vec3(0.80, 0.52, 0.08) : mix(root, tip, up);
	} else {
		tone = mix(root, mix(tip, dry, smoothstep(0.55, 1.0, INSTANCE_CUSTOM.y) * 0.8), up) * mix(0.75, 1.25, INSTANCE_CUSTOM.x);
	}
	seen = sunlight(at + vec3(0.0, 0.05, 0.0), 0.12, 0);
}

void fragment() {
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float toward = pow(clamp(dot(-view, sun_way), 0.0, 1.0), 3.0);
	vec3 n = normalize(vec3(0.0, 1.0, 0.0) + view * 0.4);
	float open = mix(0.35, 1.0, up);
	vec3 light = finale_sky.rgb * open + finale_ground.rgb * 0.25 * open;
	vec3 sun = finale_key_a_color.rgb * seen;
	light += sun * (0.30 + 0.12 * up);
	vec3 color = tone;
	vec3 through = petal > 0.25 ? color : pow(abs(color), vec3(0.8)) * vec3(1.15, 1.1, 0.45);
	ALBEDO = color * 0.7;
	EMISSION = color * light + through * sun * toward * 0.9 * up;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.85;
	SPECULAR = 0.1;
}
