shader_type spatial;
// Boot prints, bare feet and writing, pressed into the dust. Each copy says which picture it takes.
render_mode ambient_light_disabled, specular_disabled, depth_draw_never, shadows_disabled;

#include "res://game/props/moon/moon.gdshaderinc"

uniform sampler2D pressed : filter_linear_mipmap, repeat_disable; // How deep, and where.
uniform float cells = 4.0; // Pictures side by side.
uniform float first = 0.0;
uniform vec2 texel = vec2(0.001, 0.004);
uniform vec3 middle;
uniform float day = 1.0;
uniform float earthlit = 0.0;

varying vec2 cell_uv;
varying vec3 along;
varying vec3 over;
varying vec3 out_of;
varying vec3 place;
varying float lit;
varying float flip;
varying float warm; // Bare feet were warm, and darkened the dust as the hatch does.

void vertex() {
	vec2 uv = UV;
	warm = INSTANCE_CUSTOM.z;
	flip = INSTANCE_CUSTOM.y > 0.5 ? -1.0 : 1.0;
	if (flip < 0.0) uv.x = 1.0 - uv.x;
	cell_uv = vec2((uv.x + floor(INSTANCE_CUSTOM.x * 255.0 + 0.5) + first) / cells, uv.y);
	along = normalize((MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	over = normalize((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	out_of = normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - middle;
}

void fragment() {
	vec2 here = texture(pressed, cell_uv).rg;
	float x = texture(pressed, cell_uv + vec2(texel.x, 0.0)).r - texture(pressed, cell_uv - vec2(texel.x, 0.0)).r;
	float y = texture(pressed, cell_uv + vec2(0.0, texel.y)).r - texture(pressed, cell_uv - vec2(0.0, texel.y)).r;
	vec3 n = normalize(out_of - along * x * flip * 1.5 - over * y * 1.5);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	lit = mix(texture(near_map, near_uv(place.xz)).b, 1.0, earthlit);
	ALBEDO = vec3(0.27, 0.262, 0.248) * mix(0.74, 1.1, here.r) * mix(1.0, 0.5, warm);
	ALPHA = here.g;
	ROUGHNESS = 1.0;
	EMISSION = ALBEDO * vec3(0.030, 0.035, 0.045);
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? lit : 1.0) * dust(NORMAL, LIGHT, VIEW) / PI * (LIGHT_IS_DIRECTIONAL ? 1.0 : 2.0);
}
