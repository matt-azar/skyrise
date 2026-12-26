shader_type spatial;
// "There the embankment shoots forth flames of fire": bursts of burning gas, thrown out of a crack in
// the cliff, that curl up and tear apart. Each instance is one burst. Its place is the crack, with +z
// out of the rock, and its own numbers are the crack's moment, its turn in the row, chance and size.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D flames : repeat_disable, filter_linear_mipmap;
uniform vec3 low : source_color = vec3(1.0, 0.24, 0.02);
uniform vec3 mid : source_color = vec3(1.0, 0.60, 0.10);
uniform vec3 high : source_color = vec3(1.0, 0.86, 0.52);

varying float age; // 0 in the crack, 1 when it is gone.
varying float strong;
varying float frame;
varying float chance;

vec3 path(float s, float size, float sway) {
	float out_ = (1.0 - exp(-3.2 * s)) * 1.45;
	return vec3(sway * s * s * 0.5, 2.5 * pow(s, 1.7) + 0.12 * s, out_) * size;
}

void vertex() {
	vec4 own = INSTANCE_CUSTOM;
	float size = own.a;
	float turns = TIME * 1.05 / (0.75 + 0.25 * size) + own.g;
	age = fract(turns);
	float born = floor(turns) + own.g; // Every burst is another one.
	chance = fract(sin(born * 91.7 + own.b * 47.3 + own.r) * 4375.85);
	// The rock breathes: a strong jet, then a weaker one.
	float breath = 0.5 + 0.5 * sin(born * 2.1 + own.r * 1.7);
	strong = 0.50 + 0.50 * smoothstep(0.15, 0.85, breath * 0.75 + chance * 0.35);
	float sway = (chance - 0.5) * 1.5 + 0.5 * sin(TIME * 1.9 + own.r);
	vec3 here = path(age, size, sway) * mix(0.8, 1.1, strong);
	vec3 ahead = path(age + 0.05, size, sway) * mix(0.8, 1.1, strong) - here;
	mat4 to_view = VIEW_MATRIX * MODEL_MATRIX;
	vec3 middle = (to_view * vec4(here, 1.0)).xyz;
	vec2 way = (to_view * vec4(ahead, 0.0)).xy;
	float fast = length(way) / (size * 0.16); // 0 when it comes straight at the eye.
	vec2 up = fast > 0.02 ? normalize(way) : vec2(0.0, 1.0);
	float wide = size * (0.24 + 0.50 * pow(age, 0.7)) * mix(0.75, 1.1, chance) * mix(0.65, 1.0, strong);
	float long_ = wide * (1.0 + 0.95 * clamp(fast, 0.0, 1.0));
	middle.xy += vec2(up.y, -up.x) * VERTEX.x * wide + up * VERTEX.y * long_;
	POSITION = PROJECTION_MATRIX * vec4(middle, 1.0);
	UV = VERTEX.xy;
	frame = floor(mod(chance * 36.0 + age * 14.0, 36.0));
}

float picture(vec2 uv) {
	vec2 cell = vec2(mod(frame + 0.1, 6.0), floor((frame + 0.1) / 6.0));
	cell.x = floor(cell.x);
	vec2 inside = vec2((clamp(uv.x, 0.0, 1.0) * 320.0 + 5.0) / 330.0, clamp(uv.y, 0.004, 0.996));
	return texture(flames, (cell + inside) / 6.0).r;
}

void fragment() {
	float r = dot(UV, UV);
	if (r > 1.0) {
		discard;
	}
	// The hot foot of the burned pictures is its heart, and their torn tongues are its edge.
	vec2 at = vec2(0.5 + UV.x * 0.42 + (chance - 0.5) * 0.14, 0.80 - UV.y * 0.20);
	float gas = picture(at);
	float hot = (1.0 - r) * (0.62 + 0.85 * gas) - (1.0 - gas) * (0.30 + 0.55 * age) * (0.4 + r);
	hot *= strong * smoothstep(0.0, 0.10, age) * smoothstep(1.0, 0.45, age) * 1.15;
	vec3 color = low * smoothstep(0.03, 0.40, hot) * 0.70 + mid * smoothstep(0.28, 0.72, hot) * 0.62 + high * smoothstep(0.62, 1.05, hot) * 0.75;
	float near = smoothstep(0.2, 1.0, -VERTEX.z);
	ALBEDO = color * near;
	ALPHA = smoothstep(0.03, 0.45, hot) * 0.62 * near;
}
