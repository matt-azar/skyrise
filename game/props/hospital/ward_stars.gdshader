shader_type spatial;
// Light from a tin with stars punched in it, on the ceiling and the upper walls.
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled;

uniform vec3 lantern;
uniform float amount = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Distance to a five-pointed star, below 0 inside.
float star(vec2 p, float r) {
	float turn = mod(atan(p.x, p.y) + PI / 5.0, TAU / 5.0) - PI / 5.0;
	vec2 q = length(p) * vec2(cos(turn), abs(sin(turn)));
	vec2 tip = vec2(r, 0.0);
	vec2 inner = r * 0.46 * vec2(cos(PI / 5.0), sin(PI / 5.0));
	vec2 edge = inner - tip;
	vec2 out_of = q - tip;
	return dot(out_of, normalize(vec2(edge.y, -edge.x)));
}

void fragment() {
	vec3 way = normalize(world - lantern);
	float turn = atan(way.z, way.x) + TIME * 0.022;
	float up = asin(clamp(way.y, -1.0, 1.0));
	float light = 0.0;
	// Rings of holes round the tin, fewer toward its lid.
	float ring = floor(up / 0.17);
	for (float r = ring - 1.0; r <= ring + 1.0; r += 1.0) {
		float middle = (r + 0.5) * 0.17;
		if (middle < 0.02 || middle > 1.5) {
			continue;
		}
		float count = max(3.0, floor(37.0 * cos(middle)));
		float cell = floor(turn / TAU * count + 0.5 * mod(r, 2.0));
		for (float c = cell - 1.0; c <= cell + 1.0; c += 1.0) {
			vec2 id = vec2(mod(c, count), r);
			if (hash(id + 3.1) < 0.3) {
				continue;
			}
			float at = (c + 0.5 - 0.5 * mod(r, 2.0) + (hash(id) - 0.5) * 0.5) / count * TAU;
			float off = mod(turn - at + PI, TAU) - PI;
			vec2 p = vec2(off * cos(middle), up - middle - (hash(id + 7.7) - 0.5) * 0.07);
			float size = mix(0.014, 0.034, pow(hash(id + 1.9), 2.0));
			float spin = hash(id + 5.0) * TAU;
			p = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * p;
			float d = star(p, size);
			float soft = max(fwidth(up) * 1.5, 0.003);
			light += (1.0 - smoothstep(-soft, soft, d)) * mix(0.55, 1.0, hash(id + 2.2));
			light += 0.22 * exp(-dot(p, p) / (size * size * 1.6));
		}
	}
	float high = smoothstep(1.25, 2.2, world.y - lantern.y + 0.9);
	ALBEDO = vec3(1.0, 0.84, 0.55) * light * high * amount * 2.4;
}
