shader_type spatial;
// Marble in the sun of 85: people, basins, doorways. It takes the values of figure_stone.gdshader,
// so that a material of that kind can simply be given this shader.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "p85_sun.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform vec3 color : source_color = vec3(0.85, 0.80, 0.72);
uniform vec3 glow : source_color = vec3(0.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.6;
uniform float metal : hint_range(0.0, 1.0) = 0.0;
uniform float veins : hint_range(0.0, 1.0) = 0.25;
uniform vec2 seen = vec2(1.0);
uniform float shine = 0.0;
uniform float rim = 0.0;
uniform float weather = 0.5; // Lichen and rain on what looks up.
uniform float warmth = 0.0; // A little life, from a gift.
uniform vec3 second : source_color = vec3(0.75, 0.42, 0.10); // Where the paint is 0: wax in the old tree.
uniform vec3 wood : source_color = vec3(0.0); // Set, the rest is bark.

uniform bool carved = false; // People, who have the marks of the tools on them.
uniform float linen = 0.0; // Threads and creases, on a sleeve.

varying float raised_; // How raised or hollow the carving is.
varying vec3 carved_facing;
varying vec3 place;
varying vec3 own;
varying vec3 at;
varying vec3 facing;

float grain(vec3 p) {
	return fract(sin(dot(floor(p), vec3(12.99, 78.23, 37.72))) * 43758.55);
}

float cloud(vec3 p) {
	if (grain_is_read()) {
		return grain_read_3(p);
	}
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float low = mix(mix(grain(i), grain(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 0) + 0.5)), grain(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y);
	float high = mix(mix(grain(floor(i + vec3(0, 0, 1) + 0.5)), grain(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 1) + 0.5)), grain(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y);
	return mix(low, high, f.z);
}

void vertex() {
	own = VERTEX;
	raised_ = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	carved_facing = NORMAL;
	place = VERTEX + (MODEL_MATRIX[3].xyz - sun_origin) * 0.37;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	float open = COLOR.r;
	bool plain = finale_detail < 0.25 && distance(at, CAMERA_POSITION_WORLD) > 9.0; // Far off on Low, the fine grain is left out.
	float soft = cloud(place * 5.0) * 0.6 + (plain ? 0.2 : cloud(place * 19.0) * 0.4);
	float vein = veins > 0.0 && !plain ? smoothstep(0.05, 0.0, abs(cloud(place * 3.2 + soft) - 0.5)) * veins : 0.0;
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 paint = color * mix(0.86, 1.08, soft) * mix(vec3(1.0), vec3(0.72, 0.70, 0.72), vein);
	// Rain has washed what is open and left gray and gold in the folds.
	paint *= mix(vec3(0.66, 0.60, 0.50), vec3(1.0), smoothstep(0.25, 0.85, open));
	if (carved) {
		vec3 up_ = normalize(vec3(MODEL_MATRIX[0].y, MODEL_MATRIX[1].y, MODEL_MATRIX[2].y));
		vec3 cut = normalize(FRONT_FACING ? carved_facing : -carved_facing);
		float polish_ = 1.0;
		float metal_ = 0.0;
		paint = figure_carving(paint, veins, open, raised_, own, up_, distance(CAMERA_POSITION_WORLD, at), fract((place.x - own.x) * 3.7), cut, polish_, metal_);
		n = normalize(mat3(MODEL_MATRIX) * cut);
	}
	if (linen > 0.0) {
		float thread = max(abs(sin(own.z * 1900.0)), abs(sin(atan(own.x, own.y) * 170.0)));
		float near = clamp(1.6 - fwidth(own.z) * 900.0, 0.0, 1.0);
		float crease = cloud(vec3(own.x * 26.0, own.y * 26.0, own.z * 9.0 + soft * 2.0));
		paint *= mix(1.0, 0.72 + 0.34 * thread, near * linen) * mix(1.0, 0.62 + 0.62 * crease, linen);
		// A woven border at the wrist: a blue band between gold cords, with a row of leaves.
		float from_wrist = own.z - 0.122;
		float around = atan(own.x, own.y) * 14.0 / 6.2831853;
		vec2 leaf = vec2(fract(around) - 0.5, (from_wrist - 0.017) / 0.026);
		float leaves = smoothstep(0.03, -0.03, length(vec2(abs(leaf.x) + 0.13, leaf.y)) - 0.36);
		float cords = max(smoothstep(0.0016, 0.0008, abs(from_wrist - 0.003)), smoothstep(0.0016, 0.0008, abs(from_wrist - 0.031)));
		float band = smoothstep(0.002, 0.003, from_wrist) * smoothstep(0.032, 0.031, from_wrist);
		paint = mix(paint, vec3(0.035, 0.07, 0.2) * (0.7 + 0.5 * thread), band * linen);
		paint = mix(paint, vec3(0.62, 0.4, 0.12) * (0.7 + 0.5 * thread), max(cords, leaves * band) * linen);
		n = normalize(n + (vec3(crease, soft, 1.0 - crease) - 0.5) * 0.55 * linen);
	}
	if (weather > 0.0) {
		float lichen = smoothstep(0.56, 0.68, cloud(place * 7.0 + 3.0) * 0.7 + (plain ? 0.15 : cloud(place * 31.0) * 0.3) + n.y * 0.09) * weather;
		paint = mix(paint, vec3(0.62, 0.52, 0.26), lichen * 0.55);
	}
	if (wood.r > 0.0) {
		float ridge = cloud(vec3(place.x * 26.0, place.y * 5.0, place.z * 26.0)) * 0.6 + cloud(vec3(place.x * 60.0, place.y * 14.0, place.z * 60.0)) * 0.4;
		paint = wood * mix(0.45, 1.35, ridge) * mix(0.35, 1.0, open);
		paint = mix(paint, vec3(0.20, 0.23, 0.07) * (0.6 + ridge), smoothstep(0.5, 0.75, soft + n.y * 0.25) * 0.6);
	}
	float wax = 1.0 - COLOR.a;
	if (wax > 0.3) {
		// Cells with six sides, some of them full.
		vec2 q = place.zy * vec2(1.0, 1.0) * 95.0;
		vec2 r = vec2(1.0, 1.7320508);
		vec2 a = mod(q, r) - r * 0.5;
		vec2 b = mod(q - r * 0.5, r) - r * 0.5;
		vec2 c = dot(a, a) < dot(b, b) ? a : b;
		vec2 id = q - c;
		float side = max(abs(c.x), dot(abs(c), normalize(r)));
		float full = step(0.45, fract(sin(dot(id, vec2(12.9, 78.2))) * 4375.5));
		paint = mix(mix(vec3(0.16, 0.06, 0.01), second * 1.25, full), vec3(0.90, 0.62, 0.22), smoothstep(0.34, 0.44, side));
	}
	paint = mix(paint, paint * vec3(1.18, 0.88, 0.74), warmth);
	float onto = dot(n, sun_way);
	float edge_on = pow(1.0 - clamp(dot(n, normalize(CAMERA_POSITION_WORLD - at)), 0.0, 1.0), 3.0);
	// What is turned from the sun shows none of it but at its edges.
	float sun = plain && onto < -0.45 && edge_on < 0.3 ? 0.0 : sunlight(at + n * 0.03, 0.06, plain ? 0 : 1) * seen.x;
	vec3 light = mix(finale_ground.rgb, finale_sky.rgb, n.y * 0.5 + 0.5) * open * open;
	light += finale_key_b_color.rgb * max(dot(n, finale_key_b.xyz), 0.0) * open * seen.y;
	light += finale_key_a_color.rgb * sun * clamp((onto + 0.08) / 1.08, 0.0, 1.0);
	// Marble lets the sun in a little way, so its shadows begin warm.
	light += finale_key_a_color.rgb * vec3(1.0, 0.42, 0.16) * sun * smoothstep(-0.45, 0.05, onto) * (1.0 - smoothstep(0.05, 0.4, onto)) * 0.16;
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	float glint = pow(max(dot(n, normalize(view + sun_way)), 0.0), mix(60.0, 14.0, roughness)) * (1.0 - roughness) * 0.5 + wax * step(0.3, wax) * 0.15 * pow(max(dot(n, normalize(view + sun_way)), 0.0), 20.0);
	ALBEDO = paint;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = roughness;
	SPECULAR = 0.3;
	METALLIC = 0.0;
	AO = open;
	AO_LIGHT_AFFECT = 0.6;
	EMISSION = glow * open + paint * light + finale_key_a_color.rgb * sun * (glint + edge * (0.05 + rim) * open)
			+ paint * mix(finale_ground.rgb, finale_sky.rgb, smoothstep(-0.35, 0.45, reflect(-view, n).y)) * shine * open;
}
