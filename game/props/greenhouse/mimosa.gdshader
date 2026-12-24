shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Leaflets that shut in a wave from where they were touched, and leaf stalks
// that sink after them. The script only passes the touches and the time.
//
// CUSTOM0 is a leaflet's hinge and its side (-1, 1, or 0 for a stalk), CUSTOM1
// the way its rib runs, CUSTOM2 where the leaf joins the plant and its heading.

const float SPEED = 0.42;
const float STAYS = 20.0;

uniform vec4 touches[4]; // Where, and when.
uniform vec4 reaches; // How far each one spreads.
uniform float now = 0.0;

vec3 spin(vec3 v, vec3 axis, float angle) {
	return v * cos(angle) + cross(axis, v) * sin(angle) + axis * dot(axis, v) * (1.0 - cos(angle));
}

float shut(vec3 at, float late) {
	float most = 0.0;
	for (int i = 0; i < 4; i++) {
		float away = distance(at, touches[i].xyz);
		if (away > reaches[i]) {
			continue;
		}
		float since = now - touches[i].w - away / SPEED - late;
		float again = STAYS + fract(sin(dot(at, vec3(41.0, 77.0, 23.0))) * 97.0) * 4.0;
		most = max(most, smoothstep(0.0, 0.3, since) * (1.0 - smoothstep(again, again + 5.0, since)));
	}
	return most;
}

void vertex() {
	if (CUSTOM0.w != 0.0) {
		float turn = -CUSTOM0.w * shut(CUSTOM0.xyz, 0.0) * 1.42;
		VERTEX = CUSTOM0.xyz + spin(VERTEX - CUSTOM0.xyz, CUSTOM1.xyz, turn);
		NORMAL = spin(NORMAL, CUSTOM1.xyz, turn);
	}
	if (COLOR.a > 0.0) {
		vec3 across = vec3(cos(CUSTOM2.w), 0.0, -sin(CUSTOM2.w));
		float sink = shut(CUSTOM2.xyz, 0.35) * 0.75;
		VERTEX = CUSTOM2.xyz + spin(VERTEX - CUSTOM2.xyz, across, sink);
		NORMAL = spin(NORMAL, across, sink);
	}
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.x += sin(TIME * 0.9 + at.x * 3.0 + at.z * 2.0) * 0.004 * COLOR.a;
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	BACKLIGHT = ALBEDO * 0.5;
}
