// The underside of the sea around the ship, at the height of her waterline on level 55. Straight up is
// a round window onto the evening above, and past its edge the water mirrors its own dark.
// Include after deep_water.gdshaderinc.

const float TOP = 9.2;
const vec3 LANTERNS[4] = vec3[](vec3(-6.95, 2.4, 5.2), vec3(9.3, 2.4, 5.4), vec3(-17.6, 2.8, 9.9), vec3(2.4, 2.4, 13.6)); // On her rail, counted from the water

// How far outside her side a point at the waterline is. Below 0 inside.
float beside_her(vec2 at) {
	vec2 q = abs(at - vec2(-0.6, 9.4));
	return max(q.y - 4.11 * sqrt(max(1.0 - pow(min(q.x / 14.9, 1.0), 5.0), 0.0)), q.x - 14.9);
}

vec2 waves(vec2 at, float far) {
	vec2 a = texture(grain, at * 0.11 + vec2(TIME * 0.013, TIME * 0.008)).gb - 0.5;
	vec2 b = texture(grain, at.yx * 0.19 - vec2(TIME * 0.011, TIME * 0.016)).bg - 0.5;
	vec2 swell = 0.045 * vec2(cos(at.x * 1.1 + 0.6 * at.y + TIME * 0.75), cos(at.y * 1.5 - 0.7 * at.x - TIME * 0.6));
	return ((a + b) * 0.62 + swell) / (1.0 + 0.05 * far);
}

// What is seen overhead from `eye` the way `way`, which goes up. The water between is counted.
vec3 underside(vec3 eye, vec3 way) {
	float far = (bed + TOP - eye.y) / way.y;
	vec2 at = eye.xz + way.xz * far;
	vec2 slope = waves(at, far);
	vec3 down = normalize(vec3(slope.x, -1.0, slope.y));
	vec3 out_ = refract(way, down, 1.333);
	float shade = day_at(vec3(at.x, bed + 5.0, at.y));
	float net = caustic(at * 0.8);
	vec3 seen = DIM * (0.55 + 0.9 * net) + DAY * 0.05 * net * shade; // The dark below, mirrored
	if (dot(out_, out_) > 0.0) {
		float high = clamp(out_.y, 0.0, 1.0);
		vec3 dusk = mix(vec3(0.17, 0.235, 0.27), vec3(0.085, 0.145, 0.20), smoothstep(0.0, 0.8, high));
		dusk *= 0.75 + 0.5 * net + 0.5 * shade;
		for (int i = 0; i < 4; i++) { // The ship's lamps, broken up by the waves
			vec3 to = LANTERNS[i] - vec3(at.x, 0.0, at.y);
			float off = length(cross(to, out_));
			dusk += vec3(1.0, 0.50, 0.17) * (0.95 * exp(-off * off * 5.0) + 0.09 * exp(-off * 1.1)) * step(0.0, dot(to, out_));
		}
		float clear = 1.0 - pow(1.0 - clamp(out_.y, 0.0, 1.0), 4.0);
		seen = mix(seen, dusk, clear);
	}
	float side = beside_her(at);
	seen *= 0.25 + 0.75 * smoothstep(-0.2, 2.2, side); // She keeps the light off, and is mirrored
	seen += vec3(0.05, 0.085, 0.09) * smoothstep(0.30, 0.0, abs(side - 0.05)) * (0.15 + net);
	return seen * kept(far) + air(eye, way, far);
}
