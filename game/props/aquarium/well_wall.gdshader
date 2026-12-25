shader_type spatial;
// The inside of the Well, from the top: glazed tile, old brick, bare schist.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "well_water.gdshaderinc"

uniform sampler2D glaze : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D glaze_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ground; // The height of level 4's floor in the world.
uniform vec3 middle; // The Well's axis at that height.
uniform vec3 window; // Half the width of the Well along x and z, and the windows' radius.
uniform float window_height = 1.6;
uniform float brick_top = -26.4;
uniform float rock_top = -30.5;

const float TILE = 0.15;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Where the storeys' floors are, as distance from the nearest one.
float storey_line(float h) {
	if (h > -14.0) {
		return abs(h - round(h / 4.0) * 4.0);
	}
	if (h > -26.0) {
		return min(abs(h + 16.0), min(abs(h + 19.0), min(abs(h + 22.0), abs(h + 25.0))));
	}
	return 9.0;
}

void fragment() {
	vec3 normal = normalize((INV_VIEW_MATRIX * vec4(cross(dFdy(VERTEX), dFdx(VERTEX)) + VIEW * 1e-12, 0.0)).xyz);
	normal *= sign(dot(normal, CAMERA_POSITION_WORLD - world));
	vec3 at = world - middle;
	float h = world.y - ground;
	bool faces_x = abs(at.x) / window.x > abs(at.z) / window.y;
	vec2 p = vec2(faces_x ? at.z : at.x, h);
	if (h > 0.0 && h < 3.5 && length(vec2(p.x, h - window_height)) < window.z) {
		discard;
	}
	vec3 along = faces_x ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec2 cell = floor(p / TILE);
	float chance = well_grain(vec3(cell, faces_x ? 3.0 : 9.0) + sign(at.x + at.z) * 40.0);
	float stain = well_cloud(vec3(p.x * 2.2, h * 0.35, faces_x ? 4.0 : 8.0));
	float fine = well_cloud(world * 14.0);
	vec3 color;
	vec3 bump = normal;
	float gloss = 0.0;
	// Tiles fall off, few at the top and many near the bottom.
	float worn = smoothstep(-6.0, brick_top - 0.4, h);
	worn = pow(worn, 1.7) * 1.02 + 0.006;
	bool tiled = chance > worn && h > brick_top - 0.6;
	if (h < rock_top + (well_cloud(world * 1.7) - 0.5) * 1.6) {
		// Schist: folded bands with bright flecks of mica.
		float fold = well_cloud(world * 0.45) * 5.0 + well_cloud(world * 1.6) * 1.4;
		float bands = sin((h * 1.3 + p.x * 0.55 + fold) * 5.0) * 0.5 + 0.5;
		color = mix(vec3(0.045, 0.05, 0.052), vec3(0.17, 0.165, 0.15), bands * 0.7 + fine * 0.3);
		color *= 0.55 + 0.9 * well_cloud(world * 6.0);
		bump = normalize(normal + (vec3(well_cloud(world * 7.0), well_cloud(world * 7.0 + 30.0), well_cloud(world * 7.0 + 60.0)) - 0.5) * 0.9);
		gloss = step(0.955, well_grain(floor(world * 150.0))) * 0.8 + 0.1;
	} else if (tiled) {
		vec2 uv = vec2(p.x, -h) / (TILE * 8.0);
		vec3 picture = texture(glaze, uv).rgb;
		vec3 dent = texture(glaze_normal, uv).rgb * 2.0 - 1.0;
		bump = normalize(normal + (along * dent.x + vec3(0.0, 1.0, 0.0) * dent.y) * 0.7);
		vec3 paint = mix(vec3(0.045, 0.24, 0.25), vec3(0.02, 0.07, 0.16), smoothstep(3.0, -8.0, h));
		paint = mix(paint, vec3(0.03, 0.036, 0.045), smoothstep(-8.0, -20.0, h));
		float line = storey_line(h);
		if (line < 0.3) {
			paint = line < 0.15 ? vec3(0.42, 0.45, 0.4) : vec3(0.015, 0.018, 0.02);
		}
		color = paint * picture * (0.75 + 0.5 * chance);
		color *= mix(1.0, smoothstep(0.15, 0.7, stain), clamp(-h * 0.06 + 0.2, 0.0, 0.75));
		gloss = 0.55 * (1.0 - smoothstep(0.3, 0.8, stain) * 0.6);
	} else {
		// Older brick, which shows wherever the tile is gone.
		float row = floor(h / 0.076);
		vec2 brick = vec2(p.x / 0.21 + mod(row, 2.0) * 0.5, h / 0.076);
		vec2 edge = min(fract(brick), 1.0 - fract(brick)) * vec2(0.21, 0.076);
		float face = smoothstep(0.004, 0.011, min(edge.x, edge.y) + (fine - 0.5) * 0.006);
		float kind = well_grain(vec3(floor(brick), 5.0));
		vec3 clay = mix(vec3(0.14, 0.055, 0.035), vec3(0.24, 0.115, 0.07), kind) * (0.6 + 0.7 * fine);
		clay = mix(clay, vec3(0.05, 0.045, 0.04), step(0.88, kind));
		color = mix(vec3(0.15, 0.14, 0.12) * (0.5 + 0.5 * fine), clay, face);
		color = mix(color, vec3(0.04, 0.075, 0.05), smoothstep(0.55, 0.8, stain) * 0.6); // Growth.
		vec2 lean = (fract(brick) - 0.5) * (1.0 - face);
		bump = normalize(normal + along * lean.x + vec3(0.0, lean.y, 0.0) + (fine - 0.5) * 0.25);
		if (h > brick_top - 0.6) {
			color *= 0.6; // A hole where a tile was.
		}
	}
	float spot = lamp_gloss(bump, world, CAMERA_POSITION_WORLD, 60.0) * gloss;
	ALBEDO = well_water(color, bump, world, CAMERA_POSITION_WORLD, lamp_color * spot);
}
