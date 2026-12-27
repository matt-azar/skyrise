shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// What the crated window looks out on. It moves as you do, so it is really far away.

uniform float raised = 0.0;
varying vec3 eye;
varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 way = normalize(at - eye);
	vec2 p = way.xy / max(-way.z, 0.12); // On a sky far behind the glass
	float high = p.y + 0.12;
	vec3 color = mix(vec3(0.10, 0.075, 0.17), vec3(0.012, 0.014, 0.04), smoothstep(0.0, 1.1, high));
	color += vec3(0.16, 0.12, 0.3) * exp(-max(high, 0.0) * 9.0);
	vec2 cell = p * 46.0 + vec2(TIME * 0.06, 0.0);
	float star = hash(floor(cell));
	float d = length(fract(cell) - 0.3 - 0.4 * vec2(hash(floor(cell) + 3.0), hash(floor(cell) + 7.0)));
	color += vec3(0.9, 0.9, 1.0) * step(0.86, star) * smoothstep(0.11, 0.02, d) * (0.6 + 0.4 * sin(TIME * (1.0 + star * 3.0) + star * 50.0)) * step(0.0, high);
	float moon = length(p - vec2(-0.34, 0.5));
	float second = length(p - vec2(0.42, 0.24));
	color = mix(color, vec3(0.86, 0.83, 0.92) * (0.75 + 0.3 * noise(p * 22.0)), smoothstep(0.125, 0.118, moon));
	color = mix(color, vec3(0.62, 0.52, 0.86) * (0.8 + 0.3 * noise(p * 60.0)), smoothstep(0.045, 0.041, second));
	color += vec3(0.3, 0.26, 0.45) * (0.05 / (moon + 0.12));
	if (high < 0.0) { // A plain, and one light on it
		float far = 0.25 / -high;
		vec2 g = vec2(p.x * far, far);
		color = mix(vec3(0.055, 0.045, 0.09), vec3(0.09, 0.075, 0.15), noise(g * 5.0));
		color = mix(color, vec3(0.16, 0.12, 0.28), exp(high * 16.0));
	}
	float home = length((p - vec2(0.12, -0.105)) * vec2(1.0, 1.3));
	color += vec3(1.0, 0.8, 0.45) * (smoothstep(0.012, 0.004, home) * 2.0 + 0.0035 / (home + 0.012));
	ALBEDO = color * (0.75 + 0.35 * raised);
}
