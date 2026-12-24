shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Draws the light of the floor as seen from above. See light.gdshaderinc.

const vec2 PLATE = vec2(40.0, 30.0);
const int MOST = 96;

uniform sampler2D walls : filter_linear, repeat_disable; // Red is walls, green is what stands about.
uniform vec4 fixtures[MOST]; // x, z, how bright, 1 if it lies along z. Below zero is the failing one.
uniform vec4 lamps[4]; // x, z, how bright, reach.
uniform int count = 0;
uniform float strength = 1.0;

float wall(vec2 at) {
	return texture(walls, at / PLATE + 0.5).r;
}

float clear(vec2 from, vec2 to) {
	vec2 way = to - from;
	int steps = int(ceil(length(way) / 0.16));
	float left = 1.0;
	for (int i = 1; i < steps; i++) {
		left *= 1.0 - 0.75 * wall(from + way * float(i) / float(steps));
		if (left < 0.02) {
			return 0.0;
		}
	}
	return left;
}

void fragment() {
	vec2 at = (UV - 0.5) * PLATE;
	float tubes = 0.0;
	float bad = 0.0;
	for (int i = 0; i < count; i++) {
		vec4 one = fixtures[i];
		float apart = distance(at, one.xy);
		if (apart > 7.5 || one.z == 0.0) {
			continue;
		}
		vec2 along = one.w > 0.5 ? vec2(0.0, 0.4) : vec2(0.4, 0.0);
		float seen = (clear(at, one.xy + along) + clear(at, one.xy - along)) * 0.5;
		float fall = 1.0 / pow(1.0 + apart * apart / 5.2, 1.6) * (1.0 - smoothstep(5.5, 7.5, apart));
		// Nothing from outside may reach the corridor, or its turns would differ.
		float leak = (at.y < -11.8 && abs(at.x) < 12.1) != (one.y < -11.8 && abs(one.x) < 12.1) ? 0.0 : 0.03;
		float got = fall * mix(leak, 1.0, seen);
		if (one.z > 0.0) {
			tubes += got * one.z;
		} else {
			bad -= got * one.z;
		}
	}
	// Eyes even it out.
	float whole = tubes + bad;
	float evened = 1.75 / (1.0 + 0.62 * whole);
	tubes *= evened;
	bad *= evened;
	float lamp = 0.0;
	for (int i = 0; i < 4; i++) {
		float apart = distance(at, lamps[i].xy);
		if (lamps[i].z > 0.0 && apart < lamps[i].w) {
			lamp += lamps[i].z * clear(at, lamps[i].xy) / (1.0 + apart * apart * 0.22) * (1.0 - smoothstep(lamps[i].w * 0.6, lamps[i].w, apart));
		}
	}
	float near = 0.0;
	float things = 0.0;
	for (int i = 0; i < 24; i++) {
		float turn = float(i) * 2.399963;
		float away = 0.07 + 0.55 * sqrt(float(i) / 24.0);
		vec2 there = texture(walls, (at + vec2(cos(turn), sin(turn)) * away) / PLATE + 0.5).rg;
		near += there.r * (1.25 - away);
		things += there.g * (1.3 - away * 1.5);
	}
	float open = 1.0 - clamp(near / 24.0 * 0.62, 0.0, 0.6);
	open *= 1.0 - clamp(things / 24.0 * 0.8, 0.0, 0.55);
	COLOR = vec4(tubes * strength, lamp, open, bad * strength);
}
