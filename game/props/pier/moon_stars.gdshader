shader_type spatial;
render_mode unshaded, shadows_disabled;
// Tin punched full of holes in front of two mirrors: stars at several depths, without end.
uniform float power = 0.0;
varying vec3 at;
varying vec3 eye;

void vertex() {
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

vec3 dice(vec2 p) {
	vec3 q = vec3(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)), dot(p, vec2(419.2, 371.9)));
	return fract(sin(q) * 43758.5453);
}

void fragment() {
	vec3 way = normalize(at - eye);
	vec2 slope = way.xy / max(-way.z, 0.12);
	vec3 color = vec3(0.006, 0.010, 0.024);
	for (int i = 0; i < 5; i++) {
		float depth = float(i) * 0.55;
		float cell = 0.17;
		vec2 p = (at.xy + slope * depth) / cell + float(i) * 17.3;
		vec3 luck = dice(floor(p));
		vec2 off = fract(p) - 0.5 - (luck.xy - 0.5) * 0.6;
		float size = mix(0.035, 0.10, luck.z * luck.z * luck.z) * (1.0 + 0.25 * float(i));
		float blur = fwidth(p.x) + 0.01;
		float dot_ = smoothstep(size + blur, size - blur * 0.5, length(off)) * step(0.35, luck.x);
		float blink = 0.75 + 0.25 * sin(TIME * (0.6 + luck.y * 1.8) + luck.z * 40.0);
		vec3 tint = mix(vec3(1.0, 0.78, 0.42), vec3(0.62, 0.80, 1.0), step(0.62, luck.y));
		color += tint * dot_ * blink * pow(0.62, float(i)) * 1.5;
	}
	ALBEDO = color * (0.10 + 0.90 * power);
}
