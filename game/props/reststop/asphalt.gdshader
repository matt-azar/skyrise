shader_type spatial;
// Wet asphalt with its paint. The lights over it are given as rectangles and
// mirrored by arithmetic, so it needs neither a bake nor a reflection probe.
// Everything repeats every 4 meters along x, or walking the road would show.
render_mode specular_schlick_ggx;

const int LAMPS = 10;

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float road_from = 9.8; // z of the near edge line.
uniform float road_to = 14.1;
// 0 in the scripts' absence, so nothing of it is baked.
uniform float shine = 0.0;
// 1 while the player is out in the fog: the ground is then the same everywhere.
uniform float lost = 0.0;
uniform vec3 fog_light : source_color = vec3(0.2, 0.24, 0.3);
uniform vec3 lamp_at[LAMPS]; // From the floor's origin, y up.
uniform vec3 lamp_across[LAMPS]; // Half its width.
uniform vec3 lamp_up[LAMPS]; // Half its height.
uniform vec3 lamp_color[LAMPS];

varying vec3 at;

float band(float x, float middle, float half_width) {
	float w = fwidth(x) + 0.004;
	return smoothstep(half_width + w, half_width - w, abs(x - middle));
}

float cell(vec2 p, float period) {
	p.x = mod(p.x, period);
	p = fract(p * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 57.3);
}

float blotch(vec2 p, float period) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cell(i, period), cell(i + vec2(1.0, 0.0), period), f.x),
			mix(cell(i + vec2(0.0, 1.0), period), cell(i + vec2(1.0, 1.0), period), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = at.xz / 2.0;
	vec3 base = texture(color_map, uv).rgb;
	base = mix(vec3(dot(base, vec3(0.33))), base, 0.25) * vec3(0.94, 1.0, 1.06);
	float grain = texture(rough_map, uv).r;
	vec3 bump = texture(normal_map, uv).rgb * 2.0 - 1.0;
	// Off the road nothing has to repeat.
	float period = at.z > road_from ? 1.0 : 256.0;
	float worn = blotch(at.xz * 10.0, 40.0 * period) * 0.5 + blotch(at.xz * 2.5, 10.0 * period) * 0.5;
	float pool = smoothstep(0.42, 0.72, blotch(at.xz * 0.75, 3.0 * period) * 0.6 + blotch(at.xz * 2.0, 8.0 * period) * 0.28 + blotch(at.xz * 5.0, 20.0 * period) * 0.12 + 0.03);
	float wet = mix(0.45, 1.0, pool);
	float old = smoothstep(0.22, 0.5, worn) * 0.75 + 0.2;
	float road = step(road_from, at.z);
	float white = band(at.z, road_from + 0.25, 0.06) + band(at.z, road_to, 0.06);
	float dash = step(fract(at.x / 4.0), 0.5);
	float yellow = band(at.z, (road_from + road_to) * 0.5 + 0.12, 0.05) + band(at.z, (road_from + road_to) * 0.5 + 0.34, 0.05) * dash;
	base *= mix(0.55, 0.4, pool) * mix(1.1, 0.85, road);
	base = mix(base, vec3(0.62, 0.64, 0.64), white * old);
	base = mix(base, vec3(0.72, 0.42, 0.06), min(yellow, 1.0) * old);
	ALBEDO = base * (1.0 - lost);
	ROUGHNESS = mix(0.62, 0.18, wet) + grain * 0.12;
	SPECULAR = 0.5 * (1.0 - lost);
	NORMAL_MAP = vec3(bump.xy * mix(0.5, 0.15, pool) * 0.5 + 0.5, 1.0);

	vec3 eye = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz - INV_VIEW_MATRIX[3].xyz;
	vec3 look = normalize(eye);
	vec3 up = normalize(vec3(bump.x * mix(0.10, 0.02, pool), 1.0, bump.y * mix(0.10, 0.02, pool)));
	vec3 ray = reflect(look, up);
	ray.y = abs(ray.y);
	float facing = clamp(-look.y, 0.0, 1.0);
	float mirror = mix(0.11, 1.0, pow(1.0 - facing, 3.0));
	vec3 seen = vec3(0.0);
	vec3 here = vec3(at.x, 0.0, at.z);
	for (int i = 0; i < LAMPS; i++) {
		vec3 way = cross(lamp_across[i], lamp_up[i]);
		float slant = dot(ray, way);
		if (abs(slant) < 0.00001) {
			continue;
		}
		float far = dot(lamp_at[i] - here, way) / slant;
		if (far <= 0.0) {
			continue;
		}
		vec3 hit = here + ray * far - lamp_at[i];
		float wide = length(lamp_across[i]);
		float tall = length(lamp_up[i]);
		float blur = far * mix(0.30, 0.07, pool) + 0.03;
		float x = abs(dot(hit, lamp_across[i]) / wide) - wide;
		float y = abs(dot(hit, lamp_up[i]) / tall) - tall;
		// Wet ground smears a light toward the eye more than sideways.
		float share = smoothstep(blur * 0.6, -blur * 0.6, x) * smoothstep(blur * 1.8, -blur * 1.2, y);
		share *= min(1.0, wide / blur) * min(1.0, tall / blur + 0.15);
		seen += lamp_color[i] * share * exp(-far * 0.03);
	}
	vec3 glow = seen * mirror * wet * shine * (1.0 - min(white + yellow, 1.0) * old * 0.6);
	EMISSION = glow * (1.0 - lost) + base * fog_light * lost;
}
