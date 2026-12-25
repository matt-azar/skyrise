shader_type spatial;
// A small bird of the evening, or a bee. Green in the points' colors is how far out on a wing, red its darkness.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"

uniform vec3 back : source_color = vec3(0.24, 0.15, 0.08);
uniform vec3 breast : source_color = vec3(0.75, 0.36, 0.13);
uniform float flap = 0.0; // 0 folded, 1 flying.
uniform float beats = 13.0;
uniform bool swarm = false; // Many: each goes round by itself. INSTANCE_CUSTOM is its own numbers.
uniform float scatter = 0.0;

varying vec3 at;
varying vec3 facing;
varying vec2 tone;

void vertex() {
	float reach = COLOR.g;
	tone = COLOR.rb;
	float beat = sin(TIME * beats * 6.28318 + (swarm ? INSTANCE_CUSTOM.x * 90.0 : 0.0));
	vec3 p = VERTEX;
	if (swarm) {
		p.y += reach * beat * 0.7 * abs(VERTEX.x);
	} else if (reach > 0.0) {
		float side = sign(VERTEX.x);
		// Folded, the wing lies along the back.
		vec3 folded = vec3(side * (0.030 + 0.010 * reach), 0.012 + VERTEX.y * 0.3 - 0.012 * reach, VERTEX.z * 0.35 - 0.02 - reach * 0.085);
		vec3 spread = VERTEX;
		float a = beat * 0.95 * reach + 0.15;
		spread.y += abs(VERTEX.x) * sin(a);
		spread.x *= cos(a * 0.8);
		p = mix(folded, spread, flap);
	}
	if (swarm) {
		float t = TIME * mix(0.7, 1.6, INSTANCE_CUSTOM.y) + INSTANCE_CUSTOM.x * 60.0;
		vec3 path = vec3(sin(t * 1.7 + INSTANCE_CUSTOM.z * 9.0), sin(t * 2.3) * 0.8, cos(t * 1.3 + INSTANCE_CUSTOM.y * 7.0)) * mix(0.10, 0.62, INSTANCE_CUSTOM.w) * (1.0 + scatter * 1.6);
		path += vec3(sin(t * 7.1), sin(t * 9.7), cos(t * 8.3)) * 0.05;
		float turn = t * 1.9;
		p = vec3(p.x * cos(turn) + p.z * sin(turn), p.y, p.z * cos(turn) - p.x * sin(turn)) + path;
	}
	VERTEX = p;
	at = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing) * (FRONT_FACING ? 1.0 : -1.0);
	vec3 color = mix(back, breast, tone.y) * tone.x;
	float seen = sunlight(at, 0.10, 0);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	vec3 light = mix(finale_ground.rgb, finale_sky.rgb, n.y * 0.5 + 0.5) + finale_key_a_color.rgb * seen * (0.25 + 0.75 * max(dot(n, sun_way), 0.0));
	ALBEDO = color;
	ROUGHNESS = 0.7;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = color * light + finale_key_a_color.rgb * seen * pow(abs(1.0 - abs(dot(n, view))), 3.0) * 0.12;
}
