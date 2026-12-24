shader_type spatial;
// A flat sheet that looks down into a tiled swimming pool. The walls and floor
// are found by following the eye's ray into a box under the surface.
render_mode specular_schlick_ggx;

uniform vec3 half_size = vec3(4.0, 1.5, 2.0); // Half width, depth, half length.
uniform float lit = 0.0;
uniform vec3 water : source_color = vec3(0.05, 0.62, 0.66);
varying vec3 local;

float ripple(vec2 p) {
	float t = TIME * 0.35;
	return sin(p.x * 2.1 + t) + sin(p.y * 2.7 - t * 1.3 + p.x) + 0.6 * sin((p.x + p.y) * 4.3 + t * 2.1) + 0.4 * sin(p.x * 7.0 - p.y * 5.0 - t * 1.7);
}

float web(vec2 p) {
	float t = TIME * 0.4;
	vec2 q = p;
	float sum = 0.0;
	for (int i = 0; i < 3; i++) {
		q += vec2(sin(q.y * 1.7 + t + float(i)), cos(q.x * 1.9 - t * 0.8 + float(i) * 2.0)) * 0.55;
		sum += pow(1.0 - abs(sin(q.x * 1.3 + q.y * 0.9)), 7.0);
	}
	return sum;
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 eye = (inverse(MODEL_MATRIX) * INV_VIEW_MATRIX[3]).xyz;
	vec3 look = normalize(local - eye);
	float e = 0.03;
	vec2 p = local.xz;
	vec2 slope = vec2(ripple(p + vec2(e, 0.0)) - ripple(p), ripple(p + vec2(0.0, e)) - ripple(p)) / e * 0.012;
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 into = refract(look, up, 0.75);
	vec3 to_side = (sign(into) * half_size - vec3(local.x, 0.0, local.z)) / into;
	float down = -half_size.y / into.y;
	float far = min(min(to_side.x, to_side.z), down);
	vec3 hit = vec3(local.x, 0.0, local.z) + into * far;
	vec2 grid;
	float shade;
	if (far == down) {
		grid = hit.xz;
		shade = 1.0;
	} else if (far == to_side.x) {
		grid = hit.zy;
		shade = 0.72;
	} else {
		grid = hit.xy;
		shade = 0.82;
	}
	vec2 tile = abs(fract(grid / 0.15) - 0.5);
	float joint = smoothstep(0.44, 0.49, max(tile.x, tile.y)) / (1.0 + far * 0.35);
	vec3 seen = mix(vec3(0.62, 0.86, 0.86), vec3(0.30, 0.55, 0.57), joint) * shade;
	// A darker line of tiles down the middle, for swimming straight.
	if (far == down && abs(hit.z) < 0.15) {
		seen *= vec3(0.12, 0.25, 0.32);
	}
	seen *= 0.55 + 0.5 * web(hit.xz * 1.4 + hit.y);
	// Two round lamps in the far wall.
	float lamp = 0.0;
	for (float side = -1.0; side <= 1.0; side += 2.0) {
		vec3 bulb = vec3(side * half_size.x * 0.5, -0.65, -half_size.z);
		lamp += smoothstep(0.14, 0.1, distance(hit, bulb)) * 4.0 + 0.5 / (1.0 + 3.0 * dot(hit - bulb, hit - bulb));
	}
	vec3 glow = seen * water * (0.35 + lamp) * exp(-far * vec3(0.35, 0.06, 0.05));
	float mirror = pow(1.0 - clamp(-dot(look, up), 0.0, 1.0), 4.0);
	ALBEDO = vec3(0.004, 0.012, 0.014);
	ROUGHNESS = 0.06;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(up, 0.0)).xyz);
	EMISSION = glow * (1.0 - mirror) * lit * 1.3 + seen * vec3(0.004, 0.01, 0.012) * (1.0 - lit);
}
