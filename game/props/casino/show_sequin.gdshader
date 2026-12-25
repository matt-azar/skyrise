shader_type spatial;
render_mode cull_disabled;
// Sequins: each one is tilted its own way and flashes when it faces the eye just so.
uniform vec3 color : source_color = vec3(0.9, 0.4, 0.3);
uniform float size = 85.0; // Sequins in a metre.
uniform float glow = 1.0;
varying vec3 at;

vec3 hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 cell = at * size;
	vec3 own = hash(floor(cell) + 40.0);
	vec3 middle = fract(cell) - 0.5;
	vec3 flat_way = normalize(cross(dFdx(at), dFdy(at)) + vec3(1e-9));
	float off = length(middle - flat_way * dot(middle, flat_way)); // From the sequin's middle, along the cloth.
	float close = 1.0 - smoothstep(0.25, 0.9, length(fwidth(cell)));
	float round_ = mix(1.0, 1.0 - 0.65 * smoothstep(0.4, 0.52, off), close);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float turn = fract(own.x * 9.0 + dot(VIEW, own * 2.0 - 1.0) * 5.0 + dot(NORMAL, VIEW) * 2.0);
	float flash = pow(turn, 14.0);
	ALBEDO = color * (0.6 + 0.6 * own.y) * round_;
	METALLIC = 0.45;
	ROUGHNESS = 0.38;
	EMISSION = color * 0.09 * glow + mix(color, vec3(1.0), 0.55) * flash * round_ * 0.9 * glow;
}
