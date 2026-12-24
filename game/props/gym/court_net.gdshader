shader_type spatial;
// The net under a hoop. The cords are drawn hanging still; this swings them, pushes
// them out around a ball on its way through and flicks the bottom up behind it.

render_mode cull_disabled;

uniform vec3 ball = vec3(0.0); // From the middle of the hoop.
uniform float bulge = 0.0;
uniform vec2 swing = vec2(0.0);
uniform float flick = 0.0;

const float LONG = 0.43;
const float ROUND = 0.127;

void vertex() {
	float down = clamp(-VERTEX.y / LONG, 0.0, 1.0);
	VERTEX.xz += swing * down * down;
	float up = flick * down * down;
	VERTEX.y += up * 0.62;
	VERTEX.xz *= 1.0 + up * 0.75;
	if (bulge > 0.0) {
		vec3 off = VERTEX - ball;
		// Drawn in tight above the ball and stretched round it.
		float beside = exp(-off.y * off.y * 60.0);
		float gap = length(off);
		if (gap < ROUND && gap > 0.001) {
			VERTEX = ball + off / gap * ROUND;
		}
		VERTEX.y -= beside * 0.05 * down * bulge;
	}
}

void fragment() {
	ALBEDO = vec3(0.9, 0.885, 0.84);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
