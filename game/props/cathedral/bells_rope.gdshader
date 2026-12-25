shader_type spatial;
// A bell rope. The mesh hangs straight with the foot of its sally at height 0. `drop`
// is how high that is now. What would lie on the floor turns up again in a loop, as
// ringers hold it, and what is above the ceiling is folded away under it.
render_mode cull_back;

instance uniform float drop = 2.2;
instance uniform float loop_side = 1.0;
uniform float ceiling = 4.72;
uniform vec3 cobalt : source_color = vec3(0.05, 0.11, 0.42);
uniform vec3 wool : source_color = vec3(0.78, 0.74, 0.66);
uniform vec3 hemp : source_color = vec3(0.45, 0.36, 0.23);

varying float along;
varying float round_it;

const float LOW = 0.34;
const float BEND = 0.055;

void vertex() {
	along = VERTEX.y;
	round_it = UV.x;
	float y = min(VERTEX.y + drop, ceiling);
	float side = 0.0;
	if (y < LOW) {
		float over = LOW - y;
		float turn = over / BEND;
		if (turn < PI) {
			side = BEND * (1.0 - cos(turn));
			y = LOW - BEND * sin(turn);
		} else {
			side = 2.0 * BEND;
			y = LOW + over - PI * BEND;
		}
	}
	VERTEX.y = y;
	VERTEX.x += side * loop_side;
}

void fragment() {
	float strand = sin((along * 95.0 + round_it * 6.2832) * 3.0) * 0.5 + 0.5;
	vec3 color = hemp * (0.75 + 0.35 * strand);
	if (along > 0.02 && along < 0.70) {
		float band = fract((along - 0.02) / 0.2267 * 0.5 + round_it * 0.06);
		color = band < 0.5 ? cobalt : wool;
		color *= 0.72 + 0.4 * fract(sin(floor(along * 130.0) * 91.7 + floor(round_it * 26.0) * 47.3) * 4375.5);
	}
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.15;
}
