shader_type spatial;
// Everything that stands in the tide table's water: the plate, the streets, the
// town and the boats. Dry above the waves, drowned below them.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "water.gdshaderinc"
#include "pool_tide.gdshaderinc"

uniform vec3 color : source_color = vec3(1.0);
uniform float encoded = 1.0; // Meshes from pool_models.glb keep roots of colors.
uniform float windows = 0.0;
uniform vec3 shine_color : source_color = vec3(0.0);
uniform vec3 room_light : source_color = vec3(1.0, 0.96, 0.89);
uniform float room_power = 0.86;

varying vec3 world;
varying vec3 normal_out;
varying vec3 local;

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_out = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 base = color * mix(vec3(1.0), COLOR.rgb * COLOR.rgb * 2.0, encoded);
	vec3 normal = normalize(normal_out);
	if (windows > 0.0) { // Rows of windows cut into the plaster.
		float along = abs(normal.x) > abs(normal.z) ? local.z : local.x;
		vec2 cell = vec2(along / 0.0085, local.y / 0.0106);
		vec2 wide = fwidth(cell);
		vec2 f = abs(fract(cell) - 0.5);
		float hole = smoothstep(0.34, 0.24, f.x) * smoothstep(0.33, 0.23, f.y);
		float near = 1.0 - smoothstep(0.35, 0.9, max(wide.x, wide.y));
		base *= 1.0 - windows * mix(0.23, hole, near) * (1.0 - smoothstep(0.3, 0.6, normal.y));
		// Streets are dim between tall walls.
		base *= mix(0.42, 1.0, smoothstep(-0.01, 0.11, local.y));
	}
	float top = tide_height(world.xz);
	float deep = top - world.y;
	float wet = smoothstep(-0.0008, 0.0008, deep);
	// The lamps over the table, softer from one side.
	float up = normal.y * 0.5 + 0.5;
	vec3 light = room_light * room_power * (0.24 + 0.72 * up * up + 0.17 * normal.x + 0.08 * normal.z);
	if (deep > 0.0) {
		light += light_color * caustics * pow(caustic(world.xz * 3.2 + world.y), 1.5) * max(normal.y * 0.7 + 0.35, 0.0) * exp(-deep * 2.0) * 0.8;
	}
	float path = inside_box(CAMERA_POSITION_WORLD, world, box_min, vec3(box_max.x, top, box_max.z));
	vec3 kept = exp(-vec3(3.2, 0.95, 0.75) * murk * path);
	float haze = 1.0 - exp(-murk * 1.5 * path);
	// A dark, damp line where the water has just been.
	base *= 1.0 - 0.3 * smoothstep(0.03, 0.0, abs(deep)) * (1.0 - wet);
	vec3 seen = (base * light + shine_color) * kept + water_color * light_power * haze;
	seen += vec3(0.55, 0.8, 0.8) * exp(-abs(deep) * 700.0) * 0.12;
	ALBEDO = seen;
}
