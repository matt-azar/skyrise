// A shaft of white light in dust. The mesh is only the box that is looked through: for each dot the way
// through it is walked in steps, so the light is the same from outside, from within and from its ends.
// d91_beam draws the near side of the box, and d91_beam_within the far side, for eyes inside it.
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform vec3 half_size = vec3(4.0, 13.5, 4.0); // The beam runs along Y, from -y where the four meet to +y.
uniform float half_long = 13.5;
uniform vec3 off_middle = vec3(0.0); // Where the middle of the box is, seen from the beam.
uniform float near_gain = 0.34;
uniform float endless = 0.0;
uniform vec3 white : source_color = vec3(1.0, 0.95, 0.9);
uniform vec3 halo : source_color = vec3(1.0, 0.42, 0.4);
uniform float energy = 1.0;
uniform float pulse = -10.0; // How far along a wave of light is.
uniform float open_end = 0.0; // 1 where the beam has no end to fade at the middle.
uniform vec3 who = vec3(0.0, -100.0, 0.0); // The player, in the world. The dust leaves them room.
uniform vec4 own = vec4(0.0, -100.0, 0.0, 0.0); // The player's own light, in the world, and how bright it is.
uniform vec3 gold : source_color = vec3(1.0, 0.5, 0.1);

varying vec3 there;

const int STEPS = 22;

void vertex() {
	there = VERTEX;
}

void fragment() {
	mat4 back = inverse(MODEL_MATRIX);
	vec3 from = (back * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	vec3 way = normalize(there - from);
	vec3 low = (-half_size - from) / way;
	vec3 high = (half_size - from) / way;
	vec3 enter = min(low, high);
	vec3 leave = max(low, high);
	float first = max(max(enter.x, max(enter.y, enter.z)), 0.0);
	float last = min(leave.x, min(leave.y, leave.z));
	float size = max(last - first, 0.0) / float(STEPS);
	float shake = fract(52.9829 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584))));
	vec3 me = (back * vec4(who, 1.0)).xyz + off_middle;
	vec3 mine = (back * vec4(own.xyz, 1.0)).xyz + off_middle;
	float warm = 0.0;
	float t = TIME;
	float core = 0.0;
	float around = 0.0;
	for (int i = 0; i < STEPS; i++) {
		float k = first + (float(i) + shake) * size;
		vec3 p = from + way * k + off_middle;
		float s = p.y + half_long; // From where they meet.
		float share = s / (half_long * 2.0);
		float broad = 1.05 + 0.5 * share * share;
		float r = length(p.xz) / broad;
		float a = texture(dust, vec2(s * 0.016 - t * 0.006, p.x * 0.12 + p.z * 0.075)).g;
		float b = texture(dust, vec2(s * 0.021 + t * 0.008, p.z * 0.13 - p.x * 0.065 + 0.4)).g;
		float c = texture(dust, vec2(s * 0.11 - t * 0.02, (p.x - p.z) * 0.16)).r;
		float threads = smoothstep(0.42, 1.0, a + b - 0.28) * 1.7 + 0.32;
		float ends = max(smoothstep(1.0, 0.55, share + (c - 0.5) * 0.3), endless) * mix(smoothstep(-0.01, 0.03, share), 1.0, open_end);
		float room = smoothstep(0.7, 2.4, distance(p, me));
		float near = smoothstep(0.3, 5.0, k);
		float bright = 1.0 + 0.8 * exp(-s * 0.22) + 3.0 * exp(-pow((s - pulse) * 0.45, 2.0)) * step(0.0, pulse);
		float all = ends * near * bright * size * mix(near_gain, 1.0, smoothstep(5.0, 32.0, k)); // Seen from near it must leave room for the rest.
		// Round that light the white gives way, and the dust is gold.
		float close = distance(p, mine);
		warm += exp(-close * close * 0.4) * own.w * all;
		all *= 1.0 - own.w * exp(-close * close * 0.24);
		core += exp(-r * r * 1.25) * threads * (0.7 + 0.6 * c) * all * mix(0.35, 1.0, room);
		around += exp(-r * 1.5) * (0.5 + c) * all;
	}
	// Along the beam there is much more of it, so what is much grows slowly.
	core = 1.0 - exp(-core * 0.42);
	around = 1.0 - exp(-around * 0.075);
	// Thin light takes the red of the air behind it.
	ALBEDO = (mix(halo * vec3(0.9, 0.75, 0.8), white, smoothstep(0.02, 0.42, core)) * core * 1.9 + halo * around * 0.4 + gold * (1.0 - exp(-warm * 1.5)) * 1.9) * energy;
	ALPHA = 1.0;
}
