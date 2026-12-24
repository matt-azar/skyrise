// The still pool. It is only as deep as its coaming is high, so everything below is moved along
// the line from the eye until it lies just under the surface. It looks exactly as it would if
// it were many meters down.

uniform vec4 rings[8]; // x and z in the world, age in seconds, strength.
uniform float top = 0.44; // The surface, in the world.
uniform vec2 middle = vec2(-14.0, -8.0);

const float RADIUS = 3.03;
const float SQUASH = 0.021;
const vec3 DEEP = vec3(0.006, 0.030, 0.034);
const vec3 SHALLOW = vec3(0.040, 0.150, 0.150);

vec2 lean(vec2 at, float time) {
	vec2 sum = vec2(0.0);
	sum += vec2(0.8, 0.6) * cos(dot(at, vec2(0.8, 0.6)) * 3.1 + time * 0.7) * 0.012;
	sum += vec2(-0.6, 0.8) * cos(dot(at, vec2(-0.6, 0.8)) * 5.3 + time * 0.9) * 0.009;
	for (int i = 0; i < 8; i++) {
		if (rings[i].w > 0.0) {
			vec2 way = at - rings[i].xy;
			float away = length(way);
			float d = away - rings[i].z * 0.55;
			float fade = rings[i].w * exp(-rings[i].z * 0.75) / (1.0 + away);
			sum += way / max(away, 0.01) * sin(d * 34.0) * exp(-d * d * 34.0) * fade;
		}
	}
	return sum;
}

float net(vec2 at, float time) { // Light gathered by the ripples
	vec2 a = at + vec2(sin(at.y * 1.7 + time * 0.5), cos(at.x * 1.5 - time * 0.4)) * 0.5;
	float n = abs(sin(a.x * 2.1 + time * 0.3) + sin(a.y * 2.6 - time * 0.35) + sin((a.x + a.y) * 1.6 + time * 0.2));
	return pow(clamp(1.0 - n * 0.55, 0.0, 1.0), 3.0);
}

// Where the line from the eye to a point passes the surface.
vec3 crossing(vec3 at, vec3 eye) {
	return eye + (at - eye) * clamp((eye.y - top) / max(eye.y - at.y, 0.001), 0.0, 1.0);
}

vec3 lift(vec3 at, vec3 eye, float time) {
	if (at.y >= top || eye.y <= top) {
		return at;
	}
	vec3 on = crossing(at, eye);
	at.xz += lean(on.xz, time) * (top - at.y) * 0.9;
	return mix(on, at, SQUASH);
}

vec3 through_water(vec3 color, vec3 at, vec3 eye) {
	float down = max(top - at.y, 0.0);
	float far = down > 0.0 ? distance(at, crossing(at, eye)) : 0.0;
	color *= exp(-vec3(0.20, 0.075, 0.07) * down);
	return mix(color, mix(DEEP, SHALLOW, exp(-down * 0.30)), 1.0 - exp(-far * 0.105));
}
