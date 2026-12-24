shader_type spatial;
render_mode unshaded, shadows_disabled;
// The brick shaft under a sarcophagus: a box drawn from the way the eye looks
// through a flat opening. Each storey has one lamp, and the street is at the bottom.

uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 half_size = vec2(0.8, 0.3);
uniform float bottom = 262.0;
const float STOREY = 4.0;

varying vec3 eye;
varying vec3 spot;

void vertex() {
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	spot = VERTEX;
}

void fragment() {
	vec3 way = normalize(spot - eye);
	vec2 wall = half_size + 0.05;
	vec2 reach = (sign(way.xz) * wall - spot.xz) / (way.xz + sign(way.xz) * 1e-5);
	float far = min(reach.x, reach.y);
	float down = max(-way.y, 1e-4) * far;
	vec3 at = spot + way * far;
	vec3 color;
	if (down > bottom) { // The street: wet asphalt under a lamp, and now and then a cab.
		vec2 street = (spot + way * (bottom / max(-way.y, 1e-4))).xz;
		float cab = smoothstep(0.12, 0.0, length(street - vec2(mod(TIME * 0.35, 9.0) - 4.5, 0.05)));
		color = vec3(0.95, 0.62, 0.3) * 0.9 + vec3(1.0, 0.85, 0.2) * cab;
	} else {
		float along = reach.x < reach.y ? at.z : at.x;
		vec3 stone = textureLod(brick, vec2(along, down) * 0.55, clamp(log2(far * 1.2 + 1.0), 0.0, 9.0)).rgb;
		float storey = mod(down + 1.0, STOREY) - STOREY * 0.5;
		float side = mod(floor((down + 1.0) / STOREY), 2.0) * 2.0 - 1.0;
		vec3 from_lamp = vec3(at.x - side * wall.x * 0.96, storey, at.z);
		float glow = 0.55 / (0.12 + dot(from_lamp, from_lamp));
		float ledge = smoothstep(0.1, 0.06, abs(storey - 1.7));
		color = stone * mix(1.0, 0.45, ledge) * (vec3(0.16, 0.19, 0.26) + vec3(1.0, 0.62, 0.32) * min(glow, 2.4));
		color += vec3(1.0, 0.72, 0.42) * smoothstep(0.075, 0.03, length(from_lamp)) * 1.6;
		color = mix(vec3(0.05, 0.075, 0.12), color, exp(-down / 120.0));
	}
	ALBEDO = color;
}
