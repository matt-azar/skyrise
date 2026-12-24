// Bends arms along curves that the script moves. UV is the arm and how far
// along it, UV2 is a place on the web and the part: 0 skin, 1 sucker, 2 web.
// VERTEX is across, away from the suckers, and along, from the arm's middle.

const int JOINTS = 9;
uniform vec3 joints[72];
uniform vec3 unders[72]; // Which way the suckers face.
uniform int arms = 8;
uniform float thick = 1.0;

void bend(int arm, float t, out vec3 at, out vec3 along, out vec3 under) {
	float f = clamp(t, 0.0, 0.9999) * float(JOINTS - 1);
	int i = int(f);
	f -= float(i);
	int first = arm * JOINTS;
	vec3 b = joints[first + i];
	vec3 c = joints[first + i + 1];
	vec3 a = i > 0 ? joints[first + i - 1] : b * 2.0 - c;
	vec3 d = i < JOINTS - 2 ? joints[first + i + 2] : c * 2.0 - b;
	at = 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
	along = normalize((c - a) + 2.0 * (2.0 * a - 5.0 * b + 4.0 * c - d) * f + 3.0 * (3.0 * b - a - 3.0 * c + d) * f * f + vec3(0.00001));
	under = mix(unders[first + i], unders[first + i + 1], f);
	under = normalize(under - along * dot(under, along) + vec3(0.00001, 0.00002, 0.00001));
}

void place_arm(vec3 vertex, vec3 normal, vec2 uv, vec2 uv2, out vec3 at, out vec3 normal_at) {
	int arm = int(uv.x);
	vec3 along;
	vec3 under;
	bend(arm, uv.y, at, along, under);
	if (uv2.y > 1.5) {
		// The web hangs between this arm and the next, pulled in at the middle.
		int next = (arm + 1) % arms;
		float inward = 1.0 - 0.45 * sin(uv2.x * PI);
		vec3 a;
		vec3 b;
		vec3 other;
		vec3 other_under;
		bend(arm, uv.y * inward, a, along, under);
		bend(next, uv.y * inward, b, other, other_under);
		at = mix(a, b, uv2.x) - normalize(under + other_under) * 0.012 * sin(uv2.x * PI);
		normal_at = normalize(cross(b - a + vec3(0.00001), along + other));
		if (dot(normal_at, under + other_under) > 0.0) {
			normal_at = -normal_at;
		}
		return;
	}
	vec3 side = cross(under, along);
	at += (side * vertex.x - under * vertex.y + along * vertex.z) * thick;
	normal_at = normalize(side * normal.x - under * normal.y + along * normal.z);
}
