shader_type spatial;
// The spring. It mirrors the room by working out where a look would land on the walls and
// ceiling, so it needs no picture of the screen. The bottom is drawn deeper than there is room for.
// The mesh lies flat with its long side along x. Everything is in the prop's own meters.
render_mode unshaded, shadows_disabled;

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 half_size = vec2(2.7, 1.1);
uniform float ceiling = 3.34; // Above the water
uniform vec4 flames[6]; // Where lights stand above the water, and how bright
uniform vec4 rings[4]; // x, z, when, how strong
uniform float now = 0.0;
uniform vec2 falls = vec2(2.4, 0.0); // Where the trickle lands
varying vec3 place;
varying vec3 eye;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

void vertex() {
	place = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

vec2 slope_at(vec2 p) {
	vec2 slope = vec2(cos(p.x * 5.1 + TIME * 0.7 + sin(p.y * 3.0)), cos(p.y * 6.3 - TIME * 0.6 + p.x * 1.9)) * 0.006;
	vec2 off = p - falls;
	float far = length(off) + 0.001;
	slope += off / far * cos(far * 46.0 - TIME * 9.0) * 0.10 * exp(-far * 1.9);
	for (int i = 0; i < 4; i++) {
		off = p - rings[i].xy;
		far = length(off) + 0.001;
		float age = now - rings[i].z;
		float edge = far - age * 0.45;
		slope += off / far * cos(edge * 50.0) * rings[i].w * 0.16 * exp(-age * 1.1) * exp(-edge * edge * 90.0) * step(0.0, age);
	}
	return slope;
}

void fragment() {
	vec2 slope = slope_at(place.xz);
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 way = normalize(place - eye);
	// Down through the water, to the bottom or a side.
	vec3 bent = refract(way, up, 0.752);
	vec3 far = (sign(bent) * vec3(half_size.x, 0.0, half_size.y) - place) / bent;
	float to_floor = 1.5 / max(-bent.y, 0.05);
	float to_side = min(far.x, far.z);
	float gone = min(to_floor, to_side);
	vec3 hit = place + bent * gone;
	vec2 uv = to_floor < to_side ? hit.xz : (far.x < far.z ? hit.zy : hit.xy);
	vec3 below = texture(stone, uv * 0.55).rgb * vec3(0.42, 0.62, 0.60);
	below *= exp(-gone * vec3(1.35, 0.85, 0.8)) * 1.1;
	// Light that swims on the stones
	vec2 q = hit.xz * 3.2 + vec2(hit.y * 1.3);
	float net = abs(sin(q.x + sin(q.y * 1.3 + TIME * 0.5)) + sin(q.y * 1.1 + sin(q.x * 0.9 - TIME * 0.4)));
	below += vec3(0.05, 0.055, 0.04) * smoothstep(0.35, 0.0, net) * exp(-gone * 0.7);
	if (to_floor < to_side) { // Coins
		vec2 cell = floor(hit.xz * 7.0);
		vec2 in_cell = fract(hit.xz * 7.0) - 0.5 - (vec2(hash(cell), hash(cell + 7.0)) - 0.5) * 0.6;
		float coin = step(0.80, hash(cell + 3.0)) * smoothstep(0.13, 0.10, length(in_cell));
		below = mix(below, mix(vec3(0.33, 0.20, 0.07), vec3(0.22, 0.24, 0.23), step(0.5, hash(cell + 11.0))) * (0.5 + 0.9 * step(0.0, in_cell.x + in_cell.y)), coin * 0.8);
	}
	// Up to the vault
	vec3 ray = reflect(way, up);
	ray.y = max(ray.y, 0.02);
	vec3 over = place + ray * (ceiling / ray.y);
	float near = exp(-length(over.xz - place.xz) * 0.16);
	vec3 found = mix(vec3(0.020, 0.019, 0.022), vec3(0.115, 0.078, 0.047), near) * (0.75 + 0.25 * texture(stone, over.xz * 0.3).r * 2.0);
	for (int i = 0; i < 6; i++) {
		vec3 to = flames[i].xyz - place;
		float miss = length(cross(to, ray)) / max(dot(normalize(to), ray), 0.05);
		found += vec3(1.0, 0.58, 0.24) * flames[i].w * (exp(-miss * miss * 900.0) * 2.2 + exp(-miss * miss * 26.0) * 0.10);
	}
	float glance = 0.03 + 0.97 * pow(1.0 - clamp(dot(-way, up), 0.0, 1.0), 4.0);
	ALBEDO = mix(below, found, glance);
}
