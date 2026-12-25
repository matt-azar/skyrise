shader_type spatial;
// The lights of Saturn in flight. Everything about where one is comes from its four numbers and the time.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform int mode = 0; // 0 down the ladder and off in flocks, 1 round on the great rings, 2 all upward at once
uniform vec2 size = vec2(0.07, 0.16); // Smallest and largest, in meters.
uniform float energy = 1.0;
uniform float least = 0.0021; // The smallest it gets far away, for each meter of distance.
uniform float went = 0.0; // For 2: from 0 to 1.
uniform float base = 150.0;
uniform float startle = 0.0; // A push outward, for the flocks.

varying float bright;
varying vec3 tone;

float ease(float x) {
	return x * x * (3.0 - 2.0 * x);
}

vec3 place(vec4 own, float time) {
	if (mode == 1) {
		float a = own.x * 6.2831853 + time * own.w;
		return vec3(sin(a) * own.y, own.z + 0.25 * sin(time * 0.6 + own.x * 900.0), cos(a) * own.y);
	}
	if (mode == 2) {
		float t = clamp(went * 1.5 - own.x * 0.5, 0.0, 1.0);
		float up = base - 40.0 + own.y * 30.0 + t * t * 210.0;
		float a = own.z * 6.2831853 + t * 9.0 + up * 0.03;
		float r = mix(16.0, 3.2, ease(t)) * (0.5 + own.y);
		return vec3(sin(a) * r, up, cos(a) * r);
	}
	float flock = own.w;
	float t = fract(time / (52.0 + flock * 2.3) + flock * 0.381966 + (own.x - 0.5) * 0.045);
	// Down along the ladder until a certain step, then off in a wheel, and back up again.
	float step_ = 7.0 + mod(flock * 7.0, 11.0) * 3.4;
	float off = ease(smoothstep(0.34, 0.60, t)) * (1.0 - ease(smoothstep(0.72, 0.97, t)));
	float down = 1.0 - ease(smoothstep(0.0, 0.40, t)) + ease(smoothstep(0.70, 1.0, t));
	float turns = flock * 2.1 + t * 6.2831853 * (3.0 + mod(flock, 3.0)) * (mod(flock, 2.0) < 0.5 ? 1.0 : -1.0);
	float wide = 9.0 + mod(flock * 5.0, 9.0) * 1.9;
	vec3 at = vec3(sin(turns), 0.0, cos(turns)) * (1.5 + wide * off * (1.0 + startle * 0.4));
	at.y = step_ + down * (150.0 - step_) + off * sin(t * 40.0 + flock) * 2.4;
	// Each has a place of its own in the flock, which stretches as it turns.
	vec3 mine = vec3(own.x, own.y, own.z) - 0.5;
	mine += 0.16 * sin(time * vec3(1.3, 1.7, 1.1) * (0.7 + own.y) + own.zxy * 40.0);
	at += mine * mix(vec3(1.9, 16.0, 1.9), vec3(9.0, 4.0, 9.0) * (1.0 + startle), off);
	return at;
}

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	vec3 at = (MODEL_MATRIX * vec4(place(own, TIME), 1.0)).xyz;
	vec3 was = (MODEL_MATRIX * vec4(place(own, TIME - 0.10), 1.0)).xyz;
	vec3 to = at - CAMERA_POSITION_WORLD;
	float far = length(to);
	float s = max(mix(size.x, size.y, fract(own.x * 97.0 + own.y * 13.0)), far * least);
	vec3 back = -to / max(far, 0.001);
	vec3 along = at - was;
	along -= back * dot(along, back);
	float moved = length(along);
	along = moved > 0.0001 ? along / moved : INV_VIEW_MATRIX[1].xyz;
	vec3 aside = normalize(cross(along, back) + vec3(1e-12));
	float long_ = mode == 1 ? 1.0 : 1.0 + min(moved * (mode == 2 ? 3.0 : 1.1) / s, mode == 2 ? 14.0 : 3.5);
	bright = smoothstep(0.4, 2.5, far) * (0.7 + 0.3 * sin(TIME * (1.0 + own.y * 2.0) + own.x * 60.0));
	if (mode == 0) {
		bright *= smoothstep(150.0, 105.0, at.y - MODEL_MATRIX[3].y);
	} else if (mode == 2) {
		bright *= smoothstep(0.0, 0.05, went) * smoothstep(1.0, 0.85, went);
	}
	tone = mix(vec3(1.0, 0.74, 0.36), vec3(1.0, 0.93, 0.78), fract(own.y * 31.0));
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at + aside * VERTEX.x * s + along * VERTEX.y * s * long_, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float core = exp(-r * r * 34.0);
	float halo = exp(-r * 4.2) * smoothstep(1.0, 0.7, r);
	// Gold round white, so that they show on the bright sky as well as on lapis.
	ALBEDO = mix(vec3(1.05, 0.46, 0.07) * tone, vec3(3.6, 3.2, 2.4), smoothstep(0.10, 0.55, core)) * energy;
	ALPHA = clamp((halo * 1.1 + core) * bright, 0.0, 1.0);
	if (mode == 1) { // Each in a nimbus with rays, as they are drawn in gold.
		float a = atan(p.y, p.x);
		float soft = fwidth(r);
		float ring = smoothstep(0.075 + soft, 0.03, abs(r - 0.52));
		float ray = smoothstep(0.42 * (1.0 - r) + 0.02 + soft, 0.0, abs(fract(a / 6.2831853 * 12.0) - 0.5) * r * 0.9) * step(0.60, r) * smoothstep(1.0, 0.8, r);
		float light_ = smoothstep(0.34 + soft, 0.16, r);
		ALBEDO = mix(vec3(0.62, 0.30, 0.045), vec3(3.4, 3.0, 2.2), light_) * energy;
		ALPHA = clamp(max(light_, max(ring, ray * 0.85) * 0.9) * bright * 1.2, 0.0, 1.0);
	}
}
