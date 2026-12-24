shader_type spatial;
// The top of the Well. From above it is nearly black and mirrors the room, and
// from below it is the last bright thing.
render_mode cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

#include "well_water.gdshaderinc"

uniform vec4 bell; // Where the bell stands in the water: x, z, radius, and 1 if it does.
uniform vec4 ring; // A spreading ripple: x, z, seconds since it began, strength.

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float swell(vec2 p) {
	float height = sin(p.x * 3.1 + TIME * 0.5) * 0.3 + sin(p.y * 2.6 - TIME * 0.42 + p.x * 1.3) * 0.3
			+ sin((p.x + p.y) * 7.0 + TIME * 0.9) * 0.08 + sin((p.x - p.y * 1.4) * 11.0 - TIME * 1.2) * 0.04;
	if (ring.w > 0.0) {
		float away = length(p - ring.xy);
		float front = ring.z * 0.75;
		height += sin((away - front) * 26.0) * exp(-pow((away - front) * 3.2, 2.0)) * ring.w * exp(-ring.z * 0.35) * 2.2;
	}
	if (bell.w > 0.0) {
		float away = length(p - bell.xy) - bell.z;
		height += sin(away * 22.0 - TIME * 5.0) * exp(-max(away, 0.0) * 2.2) * 0.3;
	}
	return height;
}

void fragment() {
	if (bell.w > 0.0 && length(world.xz - bell.xy) < bell.z) {
		discard;
	}
	vec2 p = world.xz;
	float e = 0.02;
	float here = swell(p);
	vec3 bump = normalize(vec3((here - swell(p + vec2(e, 0.0))) / e * 0.03, 1.0, (here - swell(p + vec2(0.0, e))) / e * 0.03));
	vec3 way = normalize(world - CAMERA_POSITION_WORLD);
	if (CAMERA_POSITION_WORLD.y > world.y) {
		float edge = pow(1.0 - clamp(dot(-way, bump), 0.0, 1.0), 4.0);
		NORMAL = normalize((VIEW_MATRIX * vec4(bump, 0.0)).xyz);
		ALBEDO = vec3(0.002, 0.008, 0.01);
		ROUGHNESS = 0.05;
		SPECULAR = 0.9;
		ALPHA = mix(0.34, 0.95, edge);
	} else {
		float open = smoothstep(0.45, 0.85, abs(way.y) + (bump.x + bump.z) * 0.6);
		vec3 sky = vec3(0.5 + 0.5 * here) * light_color * light_power;
		ALBEDO = vec3(0.0);
		SPECULAR = 0.0;
		EMISSION = well_water(vec3(0.0), vec3(0.0, -1.0, 0.0), world, CAMERA_POSITION_WORLD, mix(water_color * 0.4, sky, open));
		ALPHA = 1.0;
	}
}
