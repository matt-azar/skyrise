shader_type spatial;
// Puffs of spray and mist that face the player. INSTANCE_CUSTOM is how solid it is, which picture, and its turn.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D puffs : hint_default_white, filter_linear_mipmap;
uniform vec3 light : source_color = vec3(1.0);
uniform vec3 dark : source_color = vec3(0.6, 0.7, 0.75);

varying flat vec2 cell;
varying flat float solid;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);
	float c = cos(INSTANCE_CUSTOM.z), s = sin(INSTANCE_CUSTOM.z);
	vec2 q = vec2(VERTEX.x * c - VERTEX.y * s, VERTEX.x * s + VERTEX.y * c) * vec2(size, tall);
	vec4 at = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	at.xy += q;
	POSITION = PROJECTION_MATRIX * at;
	cell = vec2(mod(INSTANCE_CUSTOM.y, 2.0), floor(INSTANCE_CUSTOM.y / 2.0));
	solid = INSTANCE_CUSTOM.x * smoothstep(0.3, 1.6, -at.z);
	UV = VERTEX.xy + 0.5;
}

void fragment() {
	float a = texture(puffs, (cell + clamp(UV, 0.004, 0.996)) * 0.5).a;
	ALBEDO = mix(dark, light, clamp(0.35 + 0.8 * (1.0 - UV.y) + (a - 0.4) * 0.4, 0.0, 1.0));
	ALPHA = a * solid;
}
