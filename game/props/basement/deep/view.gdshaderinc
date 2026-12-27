// What stands outside the chamber's windows in one year. Three round pictures, taken
// from the middle of the chamber, are set up at their real distances: what is near, what
// is further off, and the rest with the sky. The ground is flat, so whatever lies on it is
// exact. tools/deep/views.py makes the pictures, and these numbers are the same there.

const float VIEW_REACH = 2.8797933; // 165 degrees to either side of south.
const float VIEW_LOW = -0.30;
const float VIEW_TOP = 0.66;

uniform sampler2D view_far : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 view_eye = vec3(0.0); // Where the pictures were taken.
uniform vec3 view_ground = vec3(6.2, 7.3, 7.3); // How far below that the ground is, near and further off.

// Where a ray meets a wall this far away, or the ground before it, seen from the eye.
vec3 view_point(vec3 from, vec3 ray, float away, float ground) {
	vec3 at = from - view_eye;
	float a = max(dot(ray.xz, ray.xz), 0.0001);
	float b = dot(at.xz, ray.xz);
	float c = dot(at.xz, at.xz) - away * away;
	float t = (sqrt(max(b * b - a * c, 0.0)) - b) / a;
	if (ray.y < -0.0001) {
		t = min(t, max((ground + at.y) / -ray.y, 0.0));
	}
	return at + ray * t;
}

vec2 view_uv(vec3 at) {
	float along = max(length(at.xz), 0.001);
	float turn = atan(-at.x, at.z);
	return vec2(0.5 + turn / (2.0 * VIEW_REACH), (VIEW_TOP - at.y / along) / (VIEW_TOP - VIEW_LOW));
}
