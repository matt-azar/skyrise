// The light that each ditch of Malebolge has of its own, low down in it, and the light in the well.
// B17Pit sets these on every material of the level.

const int RINGS = 9;
uniform vec4 ring[RINGS]; // Inner and outer rim, the height of the floor, and how high the light reaches.
uniform vec4 ring_color[RINGS];
uniform vec3 pit = vec3(0.0); // The middle.

vec3 ditch_light(vec3 at, vec3 normal) {
	vec3 p = at - pit;
	float r = length(p.xz);
	vec2 out_ = p.xz / max(r, 0.01);
	float turn = atan(p.x, p.z);
	vec3 sum = vec3(0.0);
	for (int i = 0; i < RINGS; i++) {
		float middle = (ring[i].x + ring[i].y) * 0.5;
		float across = abs(r - middle) / ((ring[i].y - ring[i].x) * 0.5);
		if (across > 1.45) {
			continue;
		}
		float up = p.y - ring[i].z;
		float falls = exp(-max(up, 0.0) / ring[i].w) * smoothstep(1.45, 0.95, across);
		vec3 way = normalize(vec3(-out_.x * (r - middle), 1.3 - up, -out_.y * (r - middle)) + vec3(0.0001));
		float lit = clamp((dot(normal, way) + 0.45) / 1.45, 0.0, 1.0);
		float along = turn * max(middle, 1.0);
		float pool = 0.62 + 0.38 * sin(along * 0.42 + float(i) * 2.0) * sin(along * 0.19 + 1.0);
		pool *= 0.94 + 0.06 * sin(TIME * 2.3 + along * 0.5);
		sum += ring_color[i].rgb * falls * lit * pool;
	}
	return sum;
}

// Lays the air of the pit between the camera and a place: warm smoke low down, lead above it, and paler toward the hole
// in the clouds. What is far is pale and what is near is black, as in an engraving.
vec3 pit_veil(vec3 color, vec3 camera, vec3 at) {
	vec3 way = at - camera;
	float far = length(way);
	float high = (at.y + camera.y) * 0.5 - pit.y;
	float thick = 1.0 - exp(-max(far - 14.0, 0.0) * 0.0050 * mix(1.35, 0.6, smoothstep(-8.0, 34.0, high)));
	vec3 air = mix(vec3(0.040, 0.038, 0.038), vec3(0.030, 0.036, 0.046), smoothstep(-22.0, 34.0, at.y - pit.y));
	air += vec3(0.052, 0.058, 0.066) * pow(max(dot(way / max(far, 0.001), normalize(finale_key_a.xyz - camera)), 0.0), 2.5);
	return mix(color, air, thick);
}
