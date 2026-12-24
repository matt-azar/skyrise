shader_type spatial;
// Steam: many soft cards in one draw. Each drifts up through the volume by
// itself, so no script runs. Cards fade near the eye and never show an edge.
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;

uniform sampler2D waves : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(0.86, 0.9, 0.88);
uniform vec3 space = vec3(2.0, 1.5, 2.0); // Width, height and depth of the volume.
uniform bool round_space = false;
uniform float speed = 0.12; // Of the height, each second.
uniform float amount = 1.0;
uniform float strength = 0.3;
uniform float card = 1.4;

varying float fade;
varying vec2 shift;

void vertex() {
	vec4 seed = INSTANCE_CUSTOM;
	float life = fract(seed.y + TIME * speed * (0.7 + 0.6 * seed.w));
	vec2 spot = round_space ? vec2(cos(seed.x * TAU), sin(seed.x * TAU)) * sqrt(seed.z) : vec2(seed.x, seed.z) * 2.0 - 1.0;
	spot += vec2(sin(TIME * 0.21 + seed.w * 30.0), cos(TIME * 0.17 + seed.x * 30.0)) * 0.12;
	vec3 at = vec3(spot.x * space.x * 0.5, life * space.y, spot.y * space.z * 0.5);
	float grow = card * (0.55 + 0.6 * life) * (0.8 + 0.4 * seed.w);
	vec3 middle = (VIEW_MATRIX * MODEL_MATRIX * vec4(at, 1.0)).xyz;
	float spin = (seed.w - 0.5) * TIME * 0.1 + seed.z * 6.0;
	vec2 turned = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * VERTEX.xy * grow;
	POSITION = PROJECTION_MATRIX * vec4(middle + vec3(turned, 0.0), 1.0);
	fade = smoothstep(0.0, 0.2, life) * smoothstep(1.0, 0.45, life) * smoothstep(0.25, 1.3, -middle.z);
	fade *= clamp(amount * 1.6 - seed.w * 0.6, 0.0, 1.0);
	shift = seed.xy * 7.0;
}

void fragment() {
	float edge = smoothstep(1.0, 0.0, length(UV - 0.5) * 2.0);
	float body = texture(waves, UV * 0.42 + shift + TIME * vec2(0.012, 0.02)).r * 0.75 + texture(waves, UV * 0.95 + shift.yx - TIME * vec2(0.02, 0.009)).g * 0.45;
	ALBEDO = tint;
	ALPHA = edge * smoothstep(0.22, 0.95, body) * fade * strength;
}
