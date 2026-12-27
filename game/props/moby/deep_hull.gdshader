shader_type spatial;
// The Pequod's bottom: old planks under sheets of copper gone brown and green, with weed on them.
// UV is along her and around her from the keel, in meters. Corner color is shade.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "deep_water.gdshaderinc"
#include "deep_through.gdshaderinc"
#include "deep_surface.gdshaderinc"

const vec2 SHEET = vec2(1.22, 0.36); // Of copper
const float LINE = 8.55; // Where the copper ends

varying vec3 world;
varying vec3 way_up;
varying vec3 lit;
varying float near_top;

void vertex() {
	world = below_deck((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	way_up = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 lean;
	lit = lit_by(world, way_up, lean);
	near_top = exp((world.y - bed - TOP) * 0.42);
	POSITION = through(world, CAMERA_POSITION_WORLD, VIEW_MATRIX, PROJECTION_MATRIX);
}

float dice(vec2 at) {
	vec3 q = fract(vec3(at.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// A dark line `wide` meters across at `off` from its middle, no thinner than a pixel can show.
float line(float off, float wide, float pixel) {
	return clamp((wide + pixel - abs(off)) / max(pixel, 0.0005), 0.0, 1.0) * min(wide / max(pixel, 0.0005), 1.0);
}

void fragment() {
	if (in_stairwell(world, CAMERA_POSITION_WORLD)) {
		discard;
	}
	vec2 pixel = fwidth(UV);
	float height = world.y - bed;
	vec4 cloud = texture(grain, UV * 0.31);
	float broad = texture(grain, UV * 0.067 + 0.3).r;
	float fine = texture(grain, UV * 2.3).r;
	// Planks
	float strake = floor(UV.y / 0.26);
	float butt = UV.x / 5.5 + dice(vec2(strake, 3.0));
	vec3 wood = mix(vec3(0.050, 0.042, 0.032), vec3(0.085, 0.072, 0.055), dice(vec2(strake, floor(butt)))) * (0.6 + 0.8 * texture(grain, UV * vec2(0.4, 5.0)).r);
	float seams = max(line((fract(UV.y / 0.26) - 0.5) * 0.26 + 0.13 * sign(0.5 - fract(UV.y / 0.26)), 0.005, pixel.y), line((fract(butt) - 0.5) * 5.5, 0.006, pixel.x));
	wood *= 1.0 - 0.75 * seams;
	// Copper, each sheet over the edge of the one below and behind
	float row = floor(UV.y / SHEET.y);
	vec2 cell = vec2(UV.x / SHEET.x + 0.5 * mod(row, 2.0), UV.y / SHEET.y);
	vec2 id = floor(cell);
	vec2 in_sheet = fract(cell) * SHEET;
	float luck = dice(id);
	float green = smoothstep(0.35, 0.75, 0.55 * broad + 0.35 * luck + 0.35 * cloud.r);
	vec3 copper = mix(vec3(0.105, 0.058, 0.034), vec3(0.062, 0.145, 0.112), green) * (0.62 + 0.55 * dice(id + 7.0)) * (0.65 + 0.7 * fine);
	vec2 edge = min(in_sheet, SHEET - in_sheet);
	copper *= 1.0 - 0.7 * max(line(edge.x, 0.004, pixel.x), line(edge.y, 0.004, pixel.y));
	copper *= 1.0 + 0.5 * line(in_sheet.y - 0.012, 0.005, pixel.y); // The lap catches light
	if (pixel.x < 0.02) { // Nails
		float along = abs(fract(in_sheet.x / 0.05) - 0.5) * 0.05;
		float up = abs(fract(in_sheet.y / 0.05) - 0.5) * 0.05;
		float head = min(length(vec2(along, edge.y - 0.018)), length(vec2(edge.x - 0.018, up)));
		copper *= 1.0 - 0.45 * smoothstep(0.006, 0.003, head) * smoothstep(0.02, 0.006, pixel.x);
	}
	float torn = smoothstep(0.0, 0.02, texture(grain, UV * 0.9).r * 0.12 + 0.02 - edge.y * 0.25 - edge.x * 0.1);
	float gone = step(0.93, luck) + step(0.80, luck) * step(luck, 0.93) * torn; // Some sheets are lost, and some torn
	vec3 base = mix(copper, wood, max(clamp(gone, 0.0, 1.0), smoothstep(-0.02, 0.02, height - LINE - 0.02 * cloud.r)));
	// Slime and weed, thickest low down and by the water, and pale crusts
	float slime = smoothstep(0.52, 0.80, 0.5 * cloud.r + 0.5 * broad + 0.22 * smoothstep(1.4, 0.0, height - 4.8) + 0.16 * smoothstep(1.5, 0.2, abs(height - 8.6)));
	base = mix(base, vec3(0.030, 0.046, 0.018) * (0.5 + 1.1 * fine), 0.8 * slime);
	float crust = smoothstep(0.60, 0.84, texture(grain, UV * 1.3 + 0.5).r * 0.45 + 0.30 * cloud.r + 0.30 * broad + 0.07 * smoothstep(1.2, 0.0, height - 4.8)) * (0.45 + 0.75 * fine);
	base = mix(base, vec3(0.20, 0.195, 0.155) * (0.5 + 0.8 * fine), 0.75 * clamp(crust, 0.0, 1.0));
	// Light: what the bed gives back, the net of it, and the evening that comes down past her side
	vec3 normal = normalize(way_up);
	float side = 1.0 - abs(normal.y);
	float net = caustic(world.xz * 1.1 + world.y * 0.4);
	vec3 light = lit * 1.35 + vec3(0.030, 0.085, 0.100) * (0.4 + net);
	light += vec3(0.16, 0.40, 0.46) * near_top * (0.25 + 0.75 * side) * (0.45 + 1.3 * net);
	light += DAY * day_at(world) * (0.10 + 0.55 * max(-normal.z, 0.0)) * (0.4 + 1.4 * net);
	vec3 to = world - CAMERA_POSITION_WORLD;
	float far = length(to);
	vec3 color = base * clamp(COLOR.rgb * COLOR.rgb, 0.0, 1.0) * light * 1.7;
	ALBEDO = dither(color * kept(far) + air(CAMERA_POSITION_WORLD, to / far, far), FRAGCOORD.xy);
}
