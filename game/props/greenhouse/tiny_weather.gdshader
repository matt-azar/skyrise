shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
// Rain or snow in the glass case. Each flat piece carries its own place and
// speed in its color, and falls round and round without a particle system.

uniform float amount = 0.0;
uniform float snow = 0.0;
// The space it falls through, from its underside.
uniform vec3 room = vec3(0.8, 0.42, 0.5);

varying float strength;
varying vec2 across;

void vertex() {
	vec4 own = COLOR;
	float speed = mix(1.35, 0.085, snow) * (0.8 + 0.4 * own.a);
	float part = fract(own.g - TIME * speed / room.y);
	vec3 place = vec3((own.r - 0.5) * room.x, part * room.y, (own.b - 0.5) * room.z);
	place.xz += snow * 0.018 * vec2(sin(TIME * 0.9 + own.a * 40.0), cos(TIME * 0.7 + own.r * 40.0));
	vec2 size = mix(vec2(0.0009, 0.021), vec2(0.0034), snow);
	across = UV * 2.0 - 1.0;
	vec4 seen = VIEW_MATRIX * MODEL_MATRIX * vec4(place, 1.0);
	vec3 down = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	vec2 tall = mix(normalize(down.xy + vec2(0.0001)), vec2(0.0, 1.0), snow);
	vec2 wide = vec2(tall.y, -tall.x);
	seen.xy += wide * across.x * size.x * 0.5 + tall * across.y * size.y * 0.5;
	POSITION = PROJECTION_MATRIX * seen;
	NORMAL = vec3(0.0, 0.0, 1.0);
	strength = step(own.a, amount) * smoothstep(0.0, 0.05, part) * smoothstep(1.0, 0.94, part);
}

void fragment() {
	float round = smoothstep(1.0, 0.45, length(across));
	float streak = (1.0 - abs(across.x)) * smoothstep(-1.0, 0.8, across.y) * step(across.y, 0.99);
	ALBEDO = vec3(0.86, 0.92, 0.97);
	EMISSION = vec3(0.7, 0.8, 0.9) * 0.18;
	ALPHA = strength * mix(streak * 0.55, round * 0.95, snow);
	ROUGHNESS = 0.6;
}
