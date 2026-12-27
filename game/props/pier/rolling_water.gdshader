shader_type spatial;
// The duck pond's water: old, green and moving round. UV.x runs along the channel
// in meters and UV.y across it. `splash` is a ring spreading from a point: x, z, age.

uniform vec3 deep : source_color = vec3(0.07, 0.15, 0.13);
uniform vec3 shallow : source_color = vec3(0.21, 0.33, 0.27);
uniform vec3 splash = vec3(0.0, 0.0, 9.0);
uniform float flow = 0.13;

varying vec3 at;

float dice(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float swell(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	return mix(mix(dice(cell), dice(floor(cell + vec2(1, 0) + 0.5)), f.x), mix(dice(floor(cell + vec2(0, 1) + 0.5)), dice(floor(cell + vec2(1, 1) + 0.5)), f.x), f.y);
}

float height(vec2 place, vec2 world) {
	float h = swell(vec2(place.x - TIME * flow, place.y) * 13.0) * 0.6;
	h += swell(vec2(place.x - TIME * flow * 1.6, place.y) * 29.0 + 7.0) * 0.3;
	h += swell(world * 21.0 + vec2(TIME * 0.5, -TIME * 0.4)) * 0.35;
	float away = distance(world, splash.xy);
	float front = splash.z * 0.42;
	h += sin((away - front) * 95.0) * exp(-abs(away - front) * 22.0) * exp(-splash.z * 1.7) * 1.7;
	return h;
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	const float STEP = 0.006;
	float here = height(UV, at.xz);
	vec2 slope = vec2(height(UV + vec2(STEP, 0), at.xz + vec2(STEP, 0)) - here, height(UV + vec2(0, STEP), at.xz + vec2(0, STEP)) - here) / STEP;
	vec3 up = normalize(vec3(-slope.x * 0.014, 1.0, -slope.y * 0.014));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(up, 0.0)).xyz);
	float across = abs(UV.y); // 0 in mid-channel, 1 at the staves.
	float edge = smoothstep(0.6, 1.0, across);
	float scum = smoothstep(0.72, 0.9, swell(vec2(UV.x - TIME * flow * 0.8, UV.y * 0.3) * 17.0) * (0.72 + 0.38 * edge));
	float view = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(mix(deep, shallow, 0.25 + here * 0.4 - edge * 0.2), vec3(0.42, 0.43, 0.27), scum * 0.5);
	ALBEDO = mix(ALBEDO, vec3(0.5, 0.47, 0.42), view * 0.55);
	ROUGHNESS = mix(0.06, 0.6, scum);
	SPECULAR = 0.65;
}
