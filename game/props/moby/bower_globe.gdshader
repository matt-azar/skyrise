shader_type spatial;
// The glass of a snow globe and the snow in it, all on one ball.
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled;

uniform float storm = 0.0;
uniform float clock = 0.0;

varying vec3 local;
varying vec3 eye;

void vertex() {
	local = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	vec3 way = normalize(local - eye);
	vec3 up = normalize(local);
	float edge = pow(1.0 - abs(dot(up, way)), 3.0);
	float snow = 0.0;
	if (storm > 0.01) {
		for (int i = 1; i < 7; i++) { // Six sheets of snow through the ball
			vec3 p = local + way * 0.016 * float(i);
			if (length(p) > length(local)) {
				break;
			}
			float turn = clock * (0.8 + 0.1 * float(i)) * storm;
			p.xz = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * p.xz;
			p.y += clock * 0.022 * (0.7 + 0.1 * float(i));
			vec3 cell = floor(p * 190.0);
			vec3 off = fract(p * 190.0) - 0.5;
			snow += step(1.0 - 0.10 * storm, hash(cell + float(i) * 17.0)) * smoothstep(0.5, 0.15, length(off));
		}
	}
	float glint = smoothstep(0.965, 0.99, dot(up, normalize(vec3(-0.5, 0.75, 0.45))));
	ALBEDO = vec3(0.75, 0.78, 0.80) * edge * 0.6 + vec3(0.9) * clamp(snow, 0.0, 1.0) * 0.9 + glint * 0.8;
	ALPHA = clamp(edge * 0.45 + clamp(snow, 0.0, 1.0) * 0.9 + glint * 0.5, 0.0, 1.0);
}
