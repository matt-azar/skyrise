shader_type spatial;
// The pond. What it mirrors is drawn below it, upside down, so this only looks through at that, bends it where a
// ring passes, and lays the dark of the stone over it. The lights in the depth are drawn after it.
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 rings[16]; // Where each began (x, z), when, and how strong it is.
uniform float now = 0.0;
uniform float breath = 1.0; // A last trace of movement, which goes when somebody is still.
uniform vec3 deep : source_color = vec3(0.012, 0.035, 0.2);
uniform vec3 gold : source_color = vec3(1.0, 0.68, 0.25);
uniform vec3 glow_at = vec3(0.0); // Where the lights have gathered.
uniform float glow = 0.0;

varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 place_of(vec2 uv, mat4 from_clip, mat4 from_view) {
	vec4 there = from_clip * vec4(uv * 2.0 - 1.0, texture(depth, uv).r, 1.0);
	return (from_view * vec4(there.xyz / there.w, 1.0)).xyz;
}

void fragment() {
	vec2 slope = vec2(0.0);
	float crest = 0.0;
	for (int i = 0; i < 16; i++) {
		float age = now - rings[i].z;
		if (rings[i].w <= 0.0 || age < 0.0 || age > 14.0) {
			continue;
		}
		vec2 off = at.xz - rings[i].xy;
		float r = length(off);
		float x = r - age * 1.55;
		float wide = 0.10 + 0.045 * age;
		float high = rings[i].w * exp(-x * x / (wide * wide)) / (1.0 + r * 0.42) * smoothstep(14.0, 7.0, age) * smoothstep(0.0, 0.15, age);
		float wave = sin(x * 21.0 / (1.0 + age * 0.22));
		slope += off / max(r, 0.02) * wave * high;
		crest += abs(high) * (0.5 + 0.5 * wave);
	}
	slope += (vec2(cloud(at.xz * 0.9 + TIME * 0.11), cloud(at.xz * 0.9 - TIME * 0.09 + 31.0)) - 0.5) * 0.010 * breath;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 view = normalize(at - eye);
	vec2 uv = SCREEN_UV;
	vec3 there = place_of(uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	float far = clamp(distance(there, at), 0.3, 60.0);
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 back = reflect(view, n);
	back.y = -abs(back.y); // As it is drawn, below.
	vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at + back * far, 1.0));
	vec2 bent = clip.xy / clip.w * 0.5 + 0.5;
	bent = mix(uv, bent, step(0.0001, dot(slope, slope)));
	bent = clamp(bent, vec2(0.001), vec2(0.999));
	// Not what stands in front of the water.
	vec3 found = place_of(bent, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	if (found.y > at.y - 0.002) {
		bent = uv;
	}
	vec3 mirrored = texture(screen, bent).rgb;
	float look = clamp(-view.y, 0.0, 1.0);
	float clear = mix(0.50, 0.93, pow(abs(1.0 - look), 1.8));
	// The dark under it is stone: clouds of blue, and specks of gold that lie at different depths.
	vec2 low = at.xz + view.xz / max(look, 0.12) * 0.35;
	float soft = cloud(low * 0.55) * 0.5 + cloud(low * 1.7 + 9.0) * 0.3 + (finale_detail > 0.25 ? cloud(low * 6.0) * 0.2 : 0.1);
	vec3 body = deep * mix(0.12, 0.62, smoothstep(0.3, 0.75, soft));
	for (int i = 0; i < (finale_detail > 0.75 ? 2 : 1); i++) {
		vec2 q = (at.xz + view.xz / max(look, 0.12) * (0.2 + 0.7 * float(i))) * (7.0 - 2.5 * float(i));
		vec2 c = floor(q);
		float chance = hash(c + 3.0 + float(i) * 50.0);
		float speck = smoothstep(0.10, 0.0, length(fract(q) - 0.3 - 0.4 * vec2(hash(floor(c + 1.0 + 0.5)), hash(c + 2.0)))) * step(0.9, chance);
		body += gold * speck * 0.22 * smoothstep(0.12, 0.5, look);
	}
	float close = exp(-dot(at.xz - glow_at.xz, at.xz - glow_at.xz) * 0.045);
	body += vec3(0.30, 0.26, 0.17) * close * glow * 0.5;
	vec3 color = mirrored * clear * vec3(0.86, 0.93, 1.0) + body * (1.0 - clear * 0.6);
	color += vec3(0.75, 0.82, 0.95) * clamp(crest, 0.0, 1.0) * 0.16;
	ALBEDO = color;
}
