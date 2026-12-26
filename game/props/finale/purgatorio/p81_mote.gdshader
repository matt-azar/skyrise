shader_type spatial;
// The wire when it has turned to light: first a glow on the lids, and then sparks that fall into the lap, blow
// outward and rise. `shine` runs from 0 to 1 while the sun comes through.
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, shadows_disabled, cull_disabled;

uniform float shine = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.72, 0.34);

varying float bright;

float chance(float n) {
	return fract(sin(n) * 43758.5453);
}

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float mine = chance(dot(at.xz, vec2(12.99, 78.23)));
	float k = UV2.x;
	float t = shine * 1.35 - mine * 0.35;
	float size;
	if (k < 0.5) {
		// In front of the whole face, or the chin would stand out of the glow as a gray patch. It looks no larger for that.
		vec3 eye = CAMERA_POSITION_WORLD - at;
		float off = min(0.22, length(eye) * 0.4);
		float faces = smoothstep(0.0, 0.45, dot(normalize(eye), normalize(MODEL_MATRIX[2].xyz)));
		at += normalize(eye) * off;
		bright = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.42, 0.75, t)) * 0.42 * faces;
		size = 0.17 * (1.0 - off / max(length(eye), 0.001));
	} else {
		float a = chance(k * 7.31 + mine * 50.0);
		float b = chance(k * 3.17 + mine * 91.0);
		float c = chance(k * 5.77 + mine * 23.0);
		float s = clamp((t - 0.30 - a * 0.22) / 0.62, 0.0, 1.0);
		vec3 out_ = normalize(MODEL_MATRIX[2].xyz);
		vec3 side = normalize(MODEL_MATRIX[0].xyz);
		at += side * ((b - 0.5) * 0.09 + (b - 0.5) * s * 0.9 + 0.07 * sin(s * 9.0 + c * 6.0)) + out_ * (0.03 + s * (0.25 + 0.55 * c));
		at.y += -0.55 * sin(min(s * 2.2, 1.0) * PI * 0.5) * (0.5 + 0.5 * a) + smoothstep(0.3, 1.0, s) * (1.0 + 2.2 * b);
		bright = smoothstep(0.0, 0.06, s) * (1.0 - smoothstep(0.62, 1.0, s)) * (0.75 + 0.35 * sin(TIME * 9.0 + k * 2.0)) * 1.7;
		size = 0.021 + 0.012 * c + distance(at, CAMERA_POSITION_WORLD) * 0.0016;
	}
	vec3 to = normalize(CAMERA_POSITION_WORLD - at);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), to) + vec3(1e-12));
	vec2 q = (UV - 0.5) * 2.0;
	at += (right * q.x + cross(to, right) * q.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = dot(q, q);
	ALBEDO = mix(color, vec3(1.0, 0.95, 0.82), exp(-r * 9.0)) * (exp(-r * 14.0) * 2.4 + exp(-r * 3.5) * 0.35) * smoothstep(1.0, 0.7, sqrt(max(r, 0.0))) * bright;
}
