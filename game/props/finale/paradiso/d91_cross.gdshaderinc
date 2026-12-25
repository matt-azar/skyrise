// The four beams of level 91, seen in polished stone and along the edges of figures. The places
// are the same as in d91.gd.
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 cross_light : source_color = vec3(1.0, 0.93, 0.88);
uniform float cross_energy = 1.0;
uniform vec4 cross_at = vec4(0.0, 19.4, -4.0, 54.0); // In the world: where they meet, and how long each is.
uniform float wave = -10.0; // A ring of light that runs out over the land, by its distance from there.

const vec3 KNEE = vec3(0.0, -0.1, 6.2);
const vec3 FOOT = vec3(0.0, -18.4, 35.0);

float beside_beam(vec3 from, vec3 way, vec3 a, vec3 b, float rough) {
	vec3 along = b - a;
	float size = length(along);
	along /= size;
	vec3 w = from - a;
	float bend = dot(way, along);
	float d = dot(way, w);
	float e = dot(along, w);
	float t = max((bend * e - d) / max(1.0 - bend * bend, 0.001), 0.0);
	float s = clamp(e + t * bend, 0.0, size);
	t = max(dot(a + along * s - from, way), 0.0);
	float off = length(from + way * t - a - along * s);
	float broad = 1.1 + t * rough;
	return exp(-off * off / (broad * broad)) * 0.75 / broad * pow(abs(1.0 - s / size), 1.6) * smoothstep(0.0, 0.6, t);
}

// What a ray that leaves the stone meets of the beams.
float mirrored_cross(vec3 at, vec3 way, float rough) {
	vec3 p = at - cross_at.xyz;
	float far = cross_at.w;
	return beside_beam(p, way, vec3(0.0), vec3(far, 0.0, 0.0), rough) + beside_beam(p, way, vec3(0.0), vec3(-far, 0.0, 0.0), rough)
			+ beside_beam(p, way, vec3(0.0), vec3(0.0, far, 0.0), rough) + beside_beam(p, way, KNEE, FOOT, rough) * 0.35;
}

vec3 from_beam(vec3 p, vec3 n, vec3 a, vec3 b) {
	vec3 along = b - a;
	vec3 way = a + along * clamp(dot(p - a, along) / dot(along, along), 0.0, 0.9) - p;
	float far = length(way);
	return vec3(clamp(dot(n, way / max(far, 0.01)) * 0.8 + 0.2, 0.0, 1.0) / (1.0 + far * far * 0.012));
}

// The light that the beams throw on what is near them.
vec3 beside_cross(vec3 at, vec3 n) {
	vec3 p = at - cross_at.xyz;
	float far = cross_at.w;
	return cross_light * cross_energy * 0.72 * (from_beam(p, n, KNEE, FOOT) + from_beam(p, n, vec3(-far, 0.0, 0.0), vec3(far, 0.0, 0.0)) * 0.8 + from_beam(p, n, vec3(0.0), vec3(0.0, far, 0.0)) * 0.7);
}

// What an arm that begins `begin` meters out and ends at `whole` lays over what stands before its middle.
float before_arm(vec3 from, vec3 way, float far, vec3 along, float begin, float ends, float whole, float nearer) {
	float bend = dot(way, along);
	float slant = sqrt(max(1.0 - bend * bend, 0.02));
	float middle = (bend * dot(from, along) - dot(from, way)) / (slant * slant);
	float edge = middle - nearer;
	if (middle < 0.4 || far > edge) {
		return 0.0;
	}
	vec3 p = from + way * middle;
	float s = dot(p, along);
	vec3 aside = p - along * s;
	s = begin > 0.0 ? s : abs(s); // Two arms at once.
	float u = clamp((s + begin) / whole, 0.0, 1.0);
	float wide = mix(7.5, 3.2, sqrt(u));
	float inner = mix(3.4, 1.4, sqrt(u));
	float r2 = dot(aside, aside);
	float much = (mix(1.0, 0.3, u) + 1.1 * exp(-u * 11.0)) * smoothstep(1.03, 0.72, u) * smoothstep(ends + 1.6, ends - 1.6, s);
	much *= begin > 0.0 ? smoothstep(-1.6, 1.6, s) : 1.0;
	much *= smoothstep(0.4, 6.0, middle) * mix(0.07, 1.0, smoothstep(5.0, 48.0, middle)) * 1.77 / slant;
	float veil = 1.0 - exp(-0.045 * wide * exp(-r2 / (wide * wide)) * much);
	float streaks = 1.0 - exp(-0.05 * inner * exp(-r2 / (inner * inner)) * much);
	return (veil * 0.95 + streaks * 0.6) * smoothstep(edge - 1.4 * wide / slant, edge, far);
}

// A beam draws its veil only over what is behind its middle. This is for rock before it: as much at the middle, and
// less toward the eye, so that there is no hard edge between the two.
vec3 before_beams(vec3 at, vec3 eye) {
	vec3 from = eye - cross_at.xyz;
	vec3 way = at - eye;
	float far = length(way);
	way /= far;
	vec3 down = normalize(FOOT - KNEE);
	float under = smoothstep(-1.2, -5.0, dot(from - KNEE, vec3(0.0, down.z, -down.y))); // Seen from above, the slope ends the veil.
	float veil = before_arm(from, way, far, vec3(1.0, 0.0, 0.0), 0.0, 60.0, 54.0, 0.8);
	if (under > 0.0) {
		veil += under * before_arm(from - KNEE, way, far, down, 6.2, 34.1, 59.3, 2.5);
	}
	return vec3(1.0, 0.26, 0.21) * veil * cross_energy;
}

float passing_wave(vec3 at) {
	float off = distance(at, cross_at.xyz) - wave;
	return exp(-off * off * (off > 0.0 ? 0.9 : 0.02));
}
