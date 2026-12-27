shader_type spatial;
// The chamber's windows. Dark water stands behind them, or one of the six years.
render_mode unshaded, shadows_disabled;

#include "view.gdshaderinc"

uniform sampler2D view_middle : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D view_near : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D view_mover : source_color, filter_linear_mipmap, repeat_disable;
uniform float shown = 0.0; // From the dark water, 0, to the year, 1.
uniform float bright = 1.0;
uniform vec3 mist : source_color = vec3(0.6);
uniform float mist_by = 0.0; // The year is hidden in it while another comes.
uniform float floor_height = 0.0;
uniform float now = 0.0;
uniform float glitter = 0.0;
// A thing that passes: its middle at the waterline, the way it points and its size.
uniform vec3 mover_at = vec3(0.0);
uniform vec2 mover_way = vec2(1.0, 0.0);
uniform vec2 mover_size = vec2(0.0);
uniform float mover_bob = 0.0;
uniform bool mover_close = false; // In front of what stands in the middle distance.
// Smoke: the places it rises from, with its strength, how wide it is and how far the wind takes it.
uniform vec4 smoke_at[4];
uniform vec3 smoke_like[4];
uniform vec3 smoke_color : source_color = vec3(0.5);
uniform int smokes = 0;
// Birds: the way to the flock, how wide it is, and their color.
uniform vec3 birds_way = vec3(0.0);
uniform float birds_wide = 0.0;
uniform vec3 birds_color : source_color = vec3(0.1);

varying vec3 world;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(floor(i + 0.5)), hash(floor(i + vec2(1.0, 0.0) + 0.5)), f.x),
			mix(hash(floor(i + vec2(0.0, 1.0) + 0.5)), hash(floor(i + vec2(1.0, 1.0) + 0.5)), f.x), f.y);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 lake(vec3 at) {
	float along = abs(at.x) > 20.1 ? sign(at.x) * (35.0 - at.z) : at.x;
	float high = at.y - floor_height;
	float cloud = noise(vec2(along * 0.25 + now * 0.03, high * 0.5 - now * 0.02)) * 0.6 + noise(vec2(along * 0.8 - now * 0.05, high * 1.3)) * 0.4;
	return vec3(0.004, 0.010, 0.010) + vec3(0.006, 0.012, 0.012) * cloud;
}

vec4 mover(vec3 eye, vec3 ray) {
	vec2 side = vec2(-mover_way.y, mover_way.x);
	float toward = dot(ray.xz, side);
	if (abs(toward) < 0.001) {
		return vec4(0.0);
	}
	float t = dot(mover_at.xz - eye.xz, side) / toward;
	vec3 at = eye + ray * t - mover_at;
	at.y -= sin(now * 0.7) * mover_bob;
	vec2 uv = vec2(dot(at.xz, mover_way) / mover_size.x + 0.5, 1.0 - at.y / mover_size.y);
	if (t < 0.0 || uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		return vec4(0.0);
	}
	return textureLod(view_mover, uv, max(log2(t * 0.0011 * 1024.0 / mover_size.x), 0.0));
}

vec3 smoke(vec3 color, vec3 eye, vec3 ray) {
	float flat_way = max(length(ray.xz), 0.001);
	for (int i = 0; i < smokes; i++) {
		vec3 to = smoke_at[i].xyz - eye;
		float away = max(length(to.xz), 1.0);
		vec2 way = to.xz / away;
		float ahead = dot(ray.xz, way) / flat_way;
		if (ahead < 0.5) {
			continue;
		}
		float across = dot(ray.xz, vec2(-way.y, way.x)) / flat_way / ahead * away;
		float up = ray.y / flat_way / ahead * away - to.y;
		vec3 like = smoke_like[i];
		float rise = up / like.x;
		if (up < 0.0 || rise > 22.0) {
			continue;
		}
		float lean = like.z * rise * rise * 0.09 * like.x;
		float wide = like.x * (0.5 + rise * 0.34);
		float off = (across - lean) / wide;
		if (abs(off) > 1.6) {
			continue;
		}
		vec2 q = vec2((across - lean * 0.6) / like.x, rise * 0.8 - now * 0.55 * like.y);
		float cloud = noise(q * 0.9) * 0.6 + noise(q * 2.1 + vec2(3.0, now * 0.2)) * 0.4;
		float thick = smoothstep(1.35, 0.1, abs(off) + (cloud - 0.5) * 1.5) * smoothstep(22.0, 3.0, rise) * smoothstep(0.0, 0.6, rise) * smoke_at[i].w;
		color = mix(color, smoke_color * (0.8 + cloud * 0.4), clamp(thick * (0.45 + 0.7 * cloud), 0.0, 1.0));
	}
	return color;
}

// Birds on the wing, each a pair of bent strokes.
float birds(vec3 ray) {
	vec3 side = normalize(vec3(-birds_way.z, 0.0, birds_way.x));
	float ahead = dot(ray, birds_way);
	if (ahead < 0.5) {
		return 0.0;
	}
	vec2 at = vec2(dot(ray, side), ray.y - birds_way.y) / ahead;
	if (abs(at.x) > birds_wide * 1.3 || abs(at.y) > birds_wide * 0.8) {
		return 0.0;
	}
	float sum = 0.0;
	float dot_size = max(fwidth(at.x), 0.00001);
	for (int i = 0; i < 9; i++) {
		float n = float(i);
		vec2 place = vec2(hash(vec2(n, 1.0)) - 0.5 + sin(now * 0.11 + n * 2.1) * 0.12, (hash(vec2(n, 7.0)) - 0.5) * 0.7 + sin(now * 0.17 + n * 1.3) * 0.08) * birds_wide * 2.0;
		float size = birds_wide * (0.035 + 0.03 * hash(vec2(n, 4.0)));
		vec2 p = (at - place) / size;
		if (abs(p.x) > 1.2 || abs(p.y) > 1.2) {
			continue;
		}
		float beat = sin(now * (5.0 + n * 0.37) + n * 1.7) * smoothstep(-0.4, 0.4, sin(now * 0.31 + n * 2.7));
		float bend = beat * 0.55 * abs(p.x) + 0.35 * sin(min(abs(p.x), 1.0) * 3.0) - 0.15;
		float thick = 0.13 * (1.0 - abs(p.x)) + 0.05 + 0.18 * smoothstep(0.16, 0.0, abs(p.x));
		float soft = dot_size / size;
		sum = max(sum, smoothstep(thick + soft, thick - soft, abs(p.y - bend)) * smoothstep(1.05, 0.9, abs(p.x)) * min(1.0, 0.12 / soft + 0.25));
	}
	return sum;
}

void fragment() {
	vec3 color = lake(world);
	if (shown > 0.001) {
		vec3 eye = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		vec3 ray = normalize(world - eye);
		vec3 far_at = view_point(eye, ray, 1300.0, view_ground.z);
		vec3 middle_at = view_point(eye, ray, 170.0, view_ground.y);
		vec3 near_at = view_point(eye, ray, 46.0, view_ground.x);
		vec4 far = texture(view_far, view_uv(far_at));
		vec3 year = far.rgb;
		if (birds_wide > 0.0) {
			year = mix(year, birds_color, birds(ray));
		}
		vec4 middle = texture(view_middle, view_uv(middle_at));
		vec4 thing = mover_size.x > 0.0 ? mover(eye, ray) : vec4(0.0);
		// Light on the water, where the pictures say there is some.
		float wet = clamp((far.a - 0.16) * 1.25, 0.0, 1.0) * glitter;
		if (wet > 0.01 && ray.y < -0.002) {
			vec2 on = far_at.xz;
			float away = length(on);
			vec2 q = vec2(atan(on.x, on.y) * 260.0, 1300.0 / max(-ray.y * 220.0, 0.8));
			float play = noise(q * vec2(0.7, 0.8) + vec2(now * 0.35, now * 0.6)) * noise(q * vec2(1.7, 1.3) - vec2(now * 0.5, -now * 0.8));
			play = (play - 0.25) * wet * smoothstep(5.0, 60.0, away);
			year *= 1.0 + play * 1.1;
			middle.rgb *= 1.0 + play * 0.8;
		}
		if (!mover_close) {
			year = mix(year, thing.rgb, thing.a);
		}
		year = mix(year, middle.rgb, middle.a);
		if (mover_close) {
			year = mix(year, thing.rgb, thing.a);
		}
		year = smoke(year, eye, ray);
		vec4 near = texture(view_near, view_uv(near_at));
		year = mix(year, near.rgb, near.a);
		year = mix(year, mist * (0.85 + 0.3 * noise(world.xy * 0.4 + world.z * 0.4 + now * 0.1)), mist_by);
		color = mix(color, year * bright, shown);
	}
	ALBEDO = color;
}
