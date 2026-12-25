shader_type spatial;
// Birds of light. Each knows its number, and pictures hold where that number belongs in a word, in the
// letter M, on the eagle's feathers and on the page. The shader flies them from one to the other.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

const int AIR = 0;
const int WORD_A = 1;
const int WORD_B = 2;
const int EAGLE = 3;
const int PAGE = 4;
const int LETTER = 5;
const int ACROSS = 512;

uniform sampler2D word_a : filter_nearest, repeat_disable; // xyz a place, w its order from 0 to 1, or less than 0 for none.
uniform sampler2D word_b : filter_nearest, repeat_disable;
uniform sampler2D letter : filter_nearest, repeat_disable;
uniform sampler2D eagle : filter_nearest, repeat_disable; // One pose under another.
uniform sampler2D rest : filter_nearest, repeat_disable;
uniform int deep = 24; // Rows of one arrangement.
uniform int from_kind = 0;
uniform int to_kind = 0;
uniform float progress = 0.0;
uniform float rate = 0.0; // How fast that grows, for the way they face.
uniform float loose = 0.6; // How much later the last one sets out than the first.
uniform float in_order : hint_range(0.0, 1.0) = 0.0; // Whether they come in the order of writing.
uniform float through : hint_range(0.0, 1.0) = 1.0; // How far they stray through the air on their way.
uniform float last_from = 2.0; // Those from here on in the order go straight: the last letter.
uniform float scatter : hint_range(0.0, 1.0) = 0.0; // All of them up into the air, whatever they were doing.
uniform float pose = 0.0;
uniform float dusk = 0.0;
uniform float sky_size = 0.46;
uniform float page_size = 0.21;
uniform float shown : hint_range(0.0, 1.0) = 1.0;
uniform vec3 player = vec3(0.0, -100.0, 0.0); // In the prop's own space.

varying float gleam;
varying float aloft;
varying float dim;

vec4 dice(float n) {
	vec4 p = fract(vec4(n) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	p += dot(p, p.wzxy + 33.33);
	return fract((p.xxyz + p.yzzw) * p.zywx);
}

vec3 air(vec4 luck, vec4 more, float time) {
	float stream = floor(luck.x * 4.0);
	float t = time * 0.12 + stream * 1.7 - luck.y * 1.05;
	vec3 middle = vec3(sin(t) * 50.0, 32.0 + 11.0 * sin(t * 1.7 + stream), -38.0 + 30.0 * cos(t * 0.83 + stream * 2.1));
	float a = more.x * TAU + t * 5.0;
	float z = more.y * 2.0 - 1.0;
	vec3 off = vec3(cos(a) * sqrt(max(1.0 - z * z, 0.0)), z, sin(a) * sqrt(max(1.0 - z * z, 0.0))) * pow(abs(more.z), 0.4);
	float wide = 2.0 + 8.0 * (0.5 + 0.5 * sin(t * 2.3 + stream * 1.3)) * (0.35 + 0.65 * sin(luck.y * PI));
	return middle + off * wide * vec3(1.5, 0.75, 1.5);
}

vec4 place(int kind, int id, vec4 luck, vec4 more, float time) {
	ivec2 cell = ivec2(id % ACROSS, id / ACROSS);
	vec4 at = vec4(0.0, 0.0, 0.0, luck.z);
	if (kind == WORD_A) {
		at = texelFetch(word_a, cell, 0);
	} else if (kind == WORD_B) {
		at = texelFetch(word_b, cell, 0);
	} else if (kind == LETTER) {
		at = vec4(texelFetch(letter, cell, 0).xyz + vec3(0.0, 7.0, 0.0), luck.z);
	} else if (kind == PAGE) {
		at = vec4(texelFetch(rest, cell, 0).xyz, luck.z);
		float near = distance(at.xz, player.xz) * step(abs(at.y - player.y), 6.0) + 100.0 * step(6.0, abs(at.y - player.y));
		// They make way for the player, and now and then one hops up by itself.
		float up = smoothstep(6.0, 2.2, near);
		at.y += up * (1.2 + luck.w * 3.0);
		at.xz += normalize(at.xz - player.xz + vec2(0.01)) * up * (1.2 + more.x * 2.0);
		float hop = max(sin(time * (0.3 + luck.y * 0.5) + luck.x * 40.0) - 0.93, 0.0) * 14.0;
		at.y += hop * (0.3 + more.z);
		at.xz += vec2(cos(luck.w * 40.0), sin(luck.w * 40.0)) * hop * 0.8;
	} else if (kind == EAGLE) {
		int one = int(floor(pose));
		vec3 a = texelFetch(eagle, ivec2(cell.x, cell.y + one * deep), 0).xyz;
		vec3 b = texelFetch(eagle, ivec2(cell.x, cell.y + min(one + 1, 17) * deep), 0).xyz;
		at.xyz = mix(a, b, fract(pose));
	}
	if (kind == AIR || at.w < 0.0) {
		return vec4(air(luck, more, time), -1.0);
	}
	if (kind != PAGE) { // Held in the air, never quite still.
		at.xyz += sin(time * (1.1 + luck.xyz) + luck.yzw * 40.0) * 0.11;
	}
	return at;
}

vec3 fly(int id, vec4 luck, vec4 more, float time, float at_progress, out float moving) {
	vec4 a = place(from_kind, id, luck, more, time);
	vec4 b = place(to_kind, id, luck, more, time);
	float order = b.w >= 0.0 ? b.w : max(a.w, 0.0);
	float wait = mix(luck.z, order, in_order);
	float p = clamp(at_progress * (1.0 + loose) - wait * loose, 0.0, 1.0);
	p = p * p * (3.0 - 2.0 * p);
	float stray = through * (a.w >= last_from ? 0.0 : 1.0);
	vec3 middle = mix((a.xyz + b.xyz) * 0.5, air(luck, more, time) * 0.6 + (a.xyz + b.xyz) * 0.2, stray);
	vec3 at = a.xyz * (1.0 - p) * (1.0 - p) + middle * 2.0 * p * (1.0 - p) + b.xyz * p * p;
	moving = p * (1.0 - p) * 4.0;
	float up = clamp(scatter * 1.6 - luck.w * 0.6, 0.0, 1.0);
	up = up * up * (3.0 - 2.0 * up);
	moving = max(moving, up * (1.0 - up) * 4.0);
	float in_air = (a.w < 0.0 ? 1.0 - p : 0.0) + (b.w < 0.0 ? p : 0.0);
	moving = max(moving, max(in_air, up));
	return mix(at, air(luck, more, time), up);
}

void vertex() {
	int id = INSTANCE_ID;
	vec4 luck = dice(float(id) + 1.7);
	vec4 more = dice(float(id) * 1.31 + 911.3);
	float moving;
	float unused;
	vec3 at = fly(id, luck, more, TIME, progress, moving);
	vec3 next = fly(id, luck, more, TIME + 0.08, progress + rate * 0.08, unused);
	vec3 way = next - at;
	vec3 eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 to_eye = normalize(eye - at);
	bool on_page = (to_kind == PAGE && progress > 0.5) || (from_kind == PAGE && progress <= 0.5);
	aloft = on_page ? clamp(moving, 0.0, 1.0) : 1.0;
	// Held still, they look about. In flight they face where they go.
	float look = luck.y * TAU + sin(TIME * (0.2 + luck.x * 0.3) + luck.z * 9.0) * 1.2;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), to_eye) + vec3(1e-12));
	vec3 idle = on_page ? vec3(cos(look), 0.0, sin(look)) : normalize(vec3(0.0, 1.0, 0.0) + side * sin(look) * 0.7);
	way = mix(idle, normalize(way + vec3(0.00001)), smoothstep(0.01, 0.12, length(way)));
	vec3 up = normalize(mix(vec3(0.0, 1.0, 0.0), to_eye, mix(0.35, 0.9, aloft)));
	vec3 aside = normalize(cross(way, up) + vec3(1e-12));
	vec3 ahead = cross(up, aside);
	float beat = sin(TIME * mix(3.0 + luck.x * 3.0, 11.0 + luck.x * 5.0, clamp(moving, 0.0, 1.0)) + luck.w * 50.0);
	float far = distance(eye, at);
	float size = mix(page_size, sky_size, aloft) * (0.8 + 0.45 * more.w);
	size = max(size, far * 0.0021);
	bool feathered = to_kind == EAGLE && progress > 0.02;
	if (feathered) { // The feathers shine themselves; the birds only edge them. Few stay on the wing one walks on.
		size *= mix(1.0, 0.62, progress);
		float on_way = smoothstep(15.0, 17.0, pose) * smoothstep(-56.0, -48.0, at.z) * smoothstep(34.0, 24.0, at.y);
		size *= 1.0 - on_way * step(0.06, more.z);
	}
	float spread = 0.86 + 0.14 * beat;
	VERTEX = at + (aside * VERTEX.x * spread + ahead * VERTEX.z + up * abs(VERTEX.x) * beat * 0.4) * size;
	gleam = 0.72 + 0.38 * sin(TIME * (0.9 + luck.x * 1.7) + luck.y * 60.0);
	dim = shown * smoothstep(0.3, 1.0, far);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0; // x across the wings, y to the tail.
	float wing = abs(p.x);
	float line = p.y - 0.10 + wing * 0.10 - 0.42 * wing * wing * 0.0 + (wing * wing) * 0.55 - 0.18;
	float thick = 0.20 * pow(max(1.0 - wing, 0.0), 0.55);
	float bird = smoothstep(thick, thick * 0.45, abs(line)) * step(wing, 0.98);
	float body = smoothstep(0.13, 0.05, wing + max(abs(p.y + 0.02) - 0.42, 0.0) * 0.9);
	bird = max(bird, body);
	float r = length(p);
	float halo = exp(-r * r * 3.6) * smoothstep(1.0, 0.7, r);
	float hot = exp(-dot(p * vec2(1.6, 2.6), p * vec2(1.6, 2.6)) * 1.8) * bird;
	vec3 day = mix(vec3(0.40, 0.19, 0.022), vec3(1.5, 1.05, 0.4), hot * 0.42 * gleam);
	vec3 night = mix(vec3(1.25, 0.74, 0.24), vec3(2.6, 2.1, 1.3), hot) * gleam;
	vec3 color = mix(day, night, dusk) * bird;
	color += mix(vec3(0.035, 0.022, 0.006), vec3(0.34, 0.22, 0.085), dusk) * halo * gleam;
	ALBEDO = color * dim;
	ALPHA = clamp(bird * 0.96 + halo * 0.10 * (1.0 - dusk), 0.0, 1.0) * dim;
}
