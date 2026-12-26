// The stair behind an open doorway. It is not built: each point follows the look into it,
// as far as a tread, a riser, a wall or the vault.

const float HALF = 0.70;
const float TALL = 2.4;
const float TREAD = 0.32;
const float RISE = 0.19;
const float STEPS = 18.0;

struct Met {
	vec3 at; // From the middle of the threshold, with the stair toward -Z.
	vec3 normal;
	float edge; // Darker in the corners of the steps, lighter at their lips.
};

float riser_edge(float above) {
	return mix(0.55, 1.0, smoothstep(0.0, 0.06, above)) + 0.25 * smoothstep(0.025, 0.0, RISE - above);
}

// `up` is -1 for a stair that goes down.
Met stair_met(vec3 place, vec3 eye, float up) {
	vec3 way = normalize(place - eye);
	way.z = min(way.z, -0.02);
	float end = 60.0;
	vec3 normal = vec3(0.0);
	// The walls.
	if (abs(way.x) > 0.0001) {
		float t = (sign(way.x) * HALF - place.x) / way.x;
		if (t > 0.0 && t < end) {
			end = t;
			normal = vec3(-sign(way.x), 0.0, 0.0);
		}
	}
	// The vault, which goes along with the stair.
	float slope = up * RISE / TREAD;
	float climb = way.y + way.z * slope;
	if (climb > 0.0001) {
		float round_ = 0.30 * (1.0 - pow(abs(place.x / HALF), 2.0));
		float t = max(TALL + round_ - place.y, 0.0) / climb;
		if (t < end) {
			end = t;
			normal = vec3(-place.x * 0.8, -1.0, 0.0);
		}
	}
	// The step. A line runs over the lips of all of them, and the look meets the step where it goes under that line.
	float edge = 1.0;
	float ahead = -way.z;
	float falls = way.y / ahead; // How far it goes up for each meter inward.
	float under = place.y < RISE ? 0.0 : falls < slope ? (place.y - RISE) / (slope - falls) : 1000.0;
	float which = floor(under / TREAD);
	if (which < STEPS) {
		float high = up > 0.0 ? (which + 1.0) * RISE : -which * RISE;
		if (up > 0.0 && place.y < RISE) { // The first riser stands in the doorway.
			end = 0.0;
			normal = vec3(0.0, 0.0, 1.0);
			edge = riser_edge(place.y);
		} else {
			float tread = way.y < 0.0 ? (high - place.y) / way.y : 1000.0;
			float riser = (which + 1.0) * TREAD / ahead;
			if (tread < min(end, riser)) {
				end = tread;
				normal = vec3(0.0, 1.0, 0.0);
				edge = mix(1.1, 0.72, smoothstep(0.0, TREAD, ahead * tread - which * TREAD));
			} else if (up > 0.0 && riser < end) {
				end = riser;
				normal = vec3(0.0, 0.0, 1.0);
				edge = riser_edge(place.y + way.y * riser - high);
			}
		}
	}
	return Met(place + way * end, normal, edge);
}
