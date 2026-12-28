// What everything on B18 has in common: patterns laid on by where a point is in the world.
uniform sampler2D cracks : repeat_enable, filter_linear_mipmap_anisotropic; // White walls of cracks, fine ones, soft veins.
uniform sampler2D frost : repeat_enable, filter_linear_mipmap_anisotropic; // Fine frost, bubbles, wide patches.
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
const float ICE = -89.0; // The height of the lake.

vec3 sides(vec3 n) {
	vec3 w = pow(abs(n), vec3(5.0));
	return w / max(w.x + w.y + w.z, 0.0001);
}

vec4 three(sampler2D from, vec3 p, vec3 w) {
	return texture(from, p.zy) * w.x + texture(from, p.xz) * w.y + texture(from, p.xy) * w.z;
}

vec3 bent_by(sampler2D from, vec3 p, vec3 w, vec3 n, float strong) {
	vec2 x = texture(from, p.zy).xy * 2.0 - 1.0;
	vec2 y = texture(from, p.xz).xy * 2.0 - 1.0;
	vec2 z = texture(from, p.xy).xy * 2.0 - 1.0;
	return normalize(n + strong * (vec3(0.0, x.y, x.x) * w.x + vec3(y.x, 0.0, y.y) * w.y + vec3(z.x, z.y, 0.0) * w.z));
}
