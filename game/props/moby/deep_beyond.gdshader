shader_type spatial;
// A wall or ceiling that is not there. The line of sight goes on past it, over the sand, to
// far ridges and things that pass, until the water hides everything.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "deep_water.gdshaderinc"
#include "deep_sand.gdshaderinc"
#include "deep_rock.gdshaderinc"

uniform vec4 squid = vec4(0.0); // Where it hangs, out past the walls, and how much of it shows

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// The great live squid: a pulpy mass with arms that curl as if blindly.
float arms(vec3 eye, vec3 way) {
	vec3 to = squid.xyz - eye;
	vec3 right = normalize(cross(to, vec3(0.0, 1.0, 0.0)));
	vec3 up = normalize(cross(right, to));
	float along = max(dot(way, normalize(to)), 0.05);
	vec3 off = way / along * length(to) - to;
	vec2 p = vec2(dot(off, right), dot(off, up));
	float r = length(p);
	if (r > 10.0) {
		return 0.0;
	}
	float lump = texture(grain, p * 0.05 + TIME * 0.002).r;
	float mass = smoothstep(2.6, 1.0, length(p * vec2(0.9, 1.15)) + (lump - 0.5) * 2.4);
	float turn = atan(p.y, p.x);
	for (int i = 0; i < 11; i++) {
		float n = float(i);
		float a = n * 0.571 + 0.55 * sin(r * 0.62 - TIME * (0.21 + 0.03 * mod(n, 3.0)) + n * 2.3) * smoothstep(0.8, 5.0, r);
		float d = abs(mod(turn - a + PI, TAU) - PI) * r;
		float reach = 5.0 + 3.6 * fract(n * 0.618);
		mass = max(mass, smoothstep(0.42 * (1.0 - r / reach) + 0.05, 0.0, d) * step(r, reach) * (1.0 - 0.6 * r / reach));
	}
	return mass * (0.55 + 0.6 * lump);
}

// How far along a line of sight the cliffs are that go on past the room, or -1. The face at
// z 1.3 runs west and up without end, turns at x 8, and turns again behind the stairs.
float cliffs(vec3 eye, vec3 way, out vec3 normal) {
	normal = vec3(0.0, 0.0, 1.0);
	float best = 1e6;
	if (way.z < -0.0001) {
		float t = (1.5 - eye.z) / way.z;
		if (t > 0.0 && eye.x + way.x * t < 8.1) {
			best = t;
		}
		t = (-4.8 - eye.z) / way.z;
		if (t > 0.0 && t < best && eye.x + way.x * t > 8.1) {
			best = t;
		}
	}
	if (way.x < -0.0001) {
		float t = (8.1 - eye.x) / way.x;
		float z = eye.z + way.z * t;
		if (t > 0.0 && t < best && z < 1.5 && z > -4.8) {
			best = t;
			normal = vec3(1.0, 0.0, 0.0);
		}
	}
	return best < 1e5 ? best : -1.0;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 way = normalize(world - eye);
	vec3 color = air(eye, way, 60.0);
	float level = length(way.xz);
	float turn = atan(way.z, way.x) / TAU;
	// Far ridges, a little darker than the water behind them. They shift as the player walks.
	for (int i = 0; i < 2; i++) {
		float deep = 24.0 + 16.0 * float(i);
		vec2 at = eye.xz * 0.4 / deep + way.xz / max(level, 0.01);
		float bearing = atan(at.y, at.x) / TAU;
		float ridge = textureLod(grain, vec2(bearing * 2.0, 0.13 + 0.31 * float(i)), 3.0).r;
		float slope = way.y / max(level, 0.01) + (eye.y - bed) / deep;
		color *= mix(1.0, 0.72 + 0.14 * float(i), smoothstep(0.07, -0.09, slope - (ridge - 0.42) * 0.30));
	}
	// Something long goes by, once in a while, and is only a darker dark.
	float pass = fract(TIME * 0.0043) * 1.6 - 0.3;
	vec2 q = vec2((fract(turn - pass + 0.5) - 0.5) * TAU, way.y / max(level, 0.01) - 0.10 - 0.05 * sin(pass * 9.0));
	q.y += 0.018 * sin(q.x * 14.0 + TIME * 0.7);
	float body = smoothstep(0.045, 0.0, abs(q.y) - 0.055 * (1.0 - pow(abs(q.x) / 0.42, 1.6))) * smoothstep(0.42, 0.3, abs(q.x));
	color *= 1.0 - 0.3 * body;
	if (way.y < -0.002) { // The bed goes on.
		float far = (bed + 0.05 - eye.y) / way.y;
		vec3 at = eye + way * far;
		vec3 lean;
		vec3 lit = lit_by(at, vec3(0.0, 1.0, 0.0), lean);
		color = sand_color(at, vec3(0.0, 1.0, 0.0), lit, lean, far) * kept(far) + mix(air(eye, way, far), color, smoothstep(12.0, 40.0, far));
	} else if (way.y > 0.05) { // The surface, very far up.
		vec2 at = eye.xz + way.xz * 26.0 / way.y;
		vec2 off = at - SHAFT;
		color += DAY * 0.05 * exp(-dot(off, off) / 190.0) * (0.3 + 1.6 * caustic(at * 0.4)) * smoothstep(0.05, 0.4, way.y);
	}
	vec3 face;
	float there = cliffs(eye, way, face);
	float bed_at = way.y < -0.002 ? (bed + 0.05 - eye.y) / way.y : 1e6;
	if (there > 0.0 && there < bed_at && there < 45.0) {
		vec3 at = eye + way * there;
		vec3 lean;
		vec3 light = lit_by(at, face, lean) + DAY * day_at(at) * 0.3 * (0.45 + 1.5 * caustic(at.xz + at.y * 0.3));
		vec3 rock = rock_color(face.z > 0.5 ? at.xy : at.zy, vec3(0.085, 0.095, 0.09), light);
		color = rock * kept(there) + air(eye, way, there);
	}
	if (squid.w > 0.0) {
		color += vec3(0.030, 0.034, 0.030) * squid.w * arms(eye, way);
	}
	ALBEDO = dither(color, FRAGCOORD.xy);
}
