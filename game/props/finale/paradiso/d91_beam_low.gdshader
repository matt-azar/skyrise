shader_type spatial;
// The shafts of d91_beam.gdshader for Low, where they are half of the time a frame takes. They take the same values
// and look alike. The veil is looked at in three places and the streaks in two, which lie where most of their light is.
// The depth picture isn't read, because making it costs time too: a shaft is as far away as its core, or a little
// nearer, and ends in a hard line where it meets the rock.
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled, fog_disabled;

uniform float ground = 1000.0;
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform float half_long = 27.0;
uniform float begin = 0.0;
uniform float whole = 54.0;
uniform float goes_on = 0.0;
uniform float core_gain = 1.0;
uniform vec3 white : source_color = vec3(1.0, 0.95, 0.9);
uniform vec3 halo : source_color = vec3(1.0, 0.55, 0.5);
uniform float energy = 1.0;
uniform float pulse = -10.0;
uniform vec3 who = vec3(0.0, -100.0, 0.0);
uniform vec4 own = vec4(0.0, -100.0, 0.0, 0.0);
uniform vec3 gold : source_color = vec3(1.0, 0.5, 0.1);

const float WIDE = 1.9; // How many times its breadth the veil reaches, and
const float INNER = 1.5; // how many times theirs the streaks.

varying vec3 there;
varying flat vec3 from;
varying flat vec3 me;
varying flat vec3 mine;
varying flat float in_here; // How bright the player's own light is in this arm.

float along(float s) {
	float u = clamp(s / whole, 0.0, 1.2);
	float joined = smoothstep(-1.6, 1.6, s - begin) * mix(1.0, smoothstep(1.6, -1.6, s - begin - half_long * 2.0), goes_on);
	float light = mix(1.0, 0.3, u) + 1.1 * exp(-u * 11.0);
	if (pulse >= 0.0) {
		float off = (s - pulse) * 0.22;
		light += 2.2 * exp(-off * off);
	}
	return joined * light * smoothstep(1.03, 0.72, u);
}

float near_eye(float k) {
	return smoothstep(0.4, 6.0, k) * mix(0.07, 1.0, smoothstep(5.0, 48.0, k));
}

void vertex() {
	// The box fits closely round the light, which narrows toward the end of the arm.
	float s = clamp((begin + (VERTEX.y > 0.0 ? half_long * 2.0 : 0.0)) / whole, 0.0, 1.0);
	VERTEX.xz = sign(VERTEX.xz) * min(1.95 * mix(7.5, 3.2, sqrt(s)), 14.0);
	there = VERTEX;
	mat4 back = inverse(MODEL_MATRIX);
	from = (back * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	me = (back * vec4(who, 1.0)).xyz;
	mine = (back * vec4(own.xyz, 1.0)).xyz;
	in_here = own.w * step(length(mine.xz), 3.5) * along(mine.y + half_long + begin);
}

void fragment() {
	vec3 way = normalize(there - from);
	float aslant = max(1.0 - way.y * way.y, 0.0006);
	float slant = sqrt(aslant);
	float middle = -dot(from.xz, way.xz) / aslant; // Where the way passes nearest to the core.
	float k_middle = max(middle, 0.0);
	vec3 nearest = from + way * k_middle;
	float from_start = half_long + begin;
	float root = sqrt(clamp(clamp(nearest.y + from_start, begin, begin + half_long * 2.0) / whole, 0.0, 1.0));
	float broad = mix(7.5, 3.2, root);
	float r2 = dot(nearest.xz, nearest.xz);
	float aside = r2 / (broad * broad);
	float reach = broad * WIDE / slant;
	float over = abs(way.y) < 0.0001 ? 0.0001 : way.y;
	float ends_a = (-half_long - 2.0 - from.y) / over;
	float ends_b = (half_long + 2.0 - from.y) / over;
	float first = max(min(ends_a, ends_b), 0.0);
	float last = max(ends_a, ends_b);
	float low = max(middle - reach, first);
	float high = min(middle + reach, last);
	float stop = way.z < -0.0001 ? max((-ground - from.z) / way.z, 0.0) : 100000.0;
	if (high <= low || low >= stop || aside >= 3.6) {
		discard;
	}
	float t = TIME;
	float size = (high - low) / 3.0;
	float veil = 0.0;
	float clouds = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = low + (float(i) + 0.5) * size;
		vec3 p = from + way * k;
		float s = p.y + from_start;
		float cloud = texture(dust, vec2(s * 0.017 - t * 0.0035, p.x * 0.06 + p.z * 0.045)).r;
		clouds += cloud;
		float wide = 7.5 - 4.3 * sqrt(clamp(s / whole, 0.0, 1.0)); // Seen along the arm it narrows on the way.
		veil += exp(-dot(p.xz, p.xz) / (wide * wide)) * (0.32 + 1.15 * cloud * cloud) * along(s) * near_eye(k) * clamp((stop - k) / size + 0.5, 0.0, 1.0);
	}
	veil *= size;
	float streaks = 0.0;
	float inner = mix(3.4, 1.4, root);
	if (r2 < inner * inner * 5.0) {
		reach = inner * INNER / slant;
		low = max(middle - reach, first);
		high = min(middle + reach, last);
		size = max(high - low, 0.0) * 0.5;
		for (int i = 0; i < 2; i++) {
			float k = low + (float(i) + 0.5) * size;
			vec3 p = from + way * k;
			float s = p.y + from_start;
			float a = texture(dust, vec2(s * 0.0032 - t * 0.0016, p.x * 0.052 + p.z * 0.037)).g;
			float thread = smoothstep(0.38, 0.95, a * 0.8 + 0.15);
			thread *= sqrt(thread);
			float wide = 3.4 - 2.0 * sqrt(clamp(s / whole, 0.0, 1.0));
			streaks += exp(-dot(p.xz, p.xz) / (wide * wide)) * (thread * (0.4 + 0.4 * clouds) + 0.03) * along(s) * near_eye(k)
					* clamp((stop - k) / max(size, 0.001) + 0.5, 0.0, 1.0) * mix(0.3, 1.0, smoothstep(0.8, 3.0, distance(p, me)));
		}
		streaks *= size;
	}
	// The core is so fine that it is reckoned at once.
	float s = nearest.y + from_start;
	float fine = mix(0.42, 0.13, clamp(s / whole, 0.0, 1.0));
	float core = 0.0;
	if (r2 < fine * fine * 12.0) {
		float lively = 0.55 + 0.9 * texture(dust, vec2(s * 0.012 - t * 0.006, 0.31)).r;
		core = exp(-r2 / (fine * fine)) * min(1.77 * fine / slant, 9.0) * core_gain * along(s) * near_eye(k_middle) * smoothstep(-0.4, 0.4, stop - k_middle) * lively;
		core *= smoothstep(0.10, 0.26, slant); // Seen along the shaft it has no nearest place, and would end in a round hole.
	}
	veil = 1.0 - exp(-veil * 0.07);
	streaks = 1.0 - exp(-streaks * 0.36);
	core = 1.0 - exp(-core * 1.6);
	// Thin light takes the red of the air behind it.
	vec3 light = mix(halo, white, smoothstep(0.08, 0.6, streaks)) * streaks * 0.6 + white * core * 1.5;
	if (in_here > 0.0) {
		// Round the player's own light the white gives way, and the dust is gold.
		float to_mine = max(dot(mine - from, way), 0.0);
		vec3 past = from + way * to_mine - mine;
		float off2 = dot(past, past);
		float warm = in_here * near_eye(to_mine) * smoothstep(-0.5, 0.5, stop - to_mine);
		light *= 1.0 - 0.92 * clamp(warm * 1.5, 0.0, 1.0) * exp(-off2 * 0.12);
		light += gold * warm * (exp(-off2 * 0.16) * 2.0 + exp(-sqrt(off2) * 0.4) * 0.8);
	}
	light += halo * veil * 0.95;
	light *= smoothstep(3.6, 2.4, aside);
	float depth = clamp(k_middle, max(middle - broad * WIDE / slant, first), max(last, first));
	depth = max(depth - (ground < 100.0 ? 2.5 : 0.8), 0.3);
	vec4 on_screen = PROJECTION_MATRIX * VIEW_MATRIX * vec4(CAMERA_POSITION_WORLD + mat3(MODEL_MATRIX) * way * depth, 1.0);
	DEPTH = on_screen.z / on_screen.w;
	ALBEDO = light * energy;
	ALPHA = 1.0;
}
