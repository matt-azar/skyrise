shader_type spatial;
// The inside of the bell. It is far from the room's lamps and mirrors when it is
// down, so it works out its own light: one bulb, and whatever comes in at the
// ports. The vertex color's alpha says how much of it is metal.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 holes[6];
uniform vec3 hole_center;
uniform bool has_holes = false;
uniform bool inward = false; // The ball's inner face.
uniform float bulb = 1.0;
uniform vec3 outside : source_color = vec3(0.3, 0.35, 0.36);
uniform vec3 lamp_glare : source_color = vec3(0.0);

const vec3 BULB = vec3(0.0, 1.8, 0.3);

varying vec3 local;
varying vec3 normal_out;
varying vec3 eye;

void vertex() {
	local = VERTEX;
	normal_out = NORMAL * (inward ? -1.0 : 1.0);
	mat4 back = inverse(MODEL_MATRIX);
	eye = (back * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

vec3 light_from(vec3 way, float sharp) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		sum += outside * pow(max(dot(way, holes[i].xyz), 0.0), sharp) * holes[i].w * 2.6;
	}
	return sum + lamp_glare * pow(max(dot(way, holes[0].xyz), 0.0), sharp);
}

void fragment() {
	if (has_holes) {
		vec3 out_from = local - hole_center;
		for (int i = 0; i < 6; i++) {
			float along = dot(out_from, holes[i].xyz);
			if (along > 0.0 && length(out_from - holes[i].xyz * along) < holes[i].w) {
				discard;
			}
		}
	}
	vec3 normal = normalize(normal_out);
	vec3 to_bulb = BULB - local;
	float away = length(to_bulb);
	to_bulb /= away;
	vec3 warm = vec3(1.0, 0.76, 0.5) * bulb;
	vec3 light = warm * (max(dot(normal, to_bulb) * 0.75 + 0.25, 0.0) * 0.42 / (0.25 + away * away * 1.6) + 0.015);
	light += light_from(normal, 1.0) * 0.5 + outside * 0.06;
	light *= smoothstep(0.3, 1.5, local.y) * 0.62 + 0.38;
	// Darker in the corner where the ball meets each rim.
	for (int i = 0; i < 6; i++) {
		vec3 from = local - hole_center;
		float along = dot(from, holes[i].xyz);
		if (along > 0.0 && inward) {
			light *= mix(0.45, 1.0, smoothstep(0.045, 0.16, length(from - holes[i].xyz * along) - holes[i].w));
		}
	}
	vec3 way = normalize(local - eye);
	vec3 bounce = reflect(way, normal);
	float metal = COLOR.a;
	vec3 mirror = light_from(bounce, 5.0) * 1.6 + warm * (pow(max(dot(bounce, to_bulb), 0.0), 26.0) * 2.4 + 0.05 + 0.32 * smoothstep(-0.2, 0.9, bounce.y) * smoothstep(1.1, 0.5, bounce.y));
	float edge = pow(1.0 - abs(dot(way, normal)), 4.0);
	ALBEDO = mix(COLOR.rgb * light + mirror * (0.025 + 0.3 * edge), COLOR.rgb * (max(mirror, vec3(0.0)) + light * 0.3), metal);
}
