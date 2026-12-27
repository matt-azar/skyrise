shader_type spatial;
// Walls and roofs of the city.
//
// UV counts windows across and floors up, so a window never gets cut. COLOR
// holds: r a random number for the building, g its style, b its height / 500 m.
// Window edges are filtered exactly, so distant facades fade to an even tone
// instead of shimmering.

uniform float lit_share = 0.03;
uniform vec3 lit_color : source_color = vec3(1.0, 0.76, 0.48);
uniform float lit_energy = 1.5;
// The end of the finale: windows come on for good, outward from the tower. See City.wake().
uniform float woken = 0.0; // How far that has come, in meters.
uniform float woken_share = 0.16;
uniform float hush = 0.0; // Before it, the city goes dark.

varying vec3 world;
varying flat vec4 building;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

// How much of a pixel of width w at x is inside a repeating stripe from a to b.
float stripe(float x, float a, float b, float w) {
	vec2 e = vec2(x + w * 0.5, x - w * 0.5);
	vec2 full = floor(e) * (b - a) + clamp(fract(e) - a, 0.0, b - a);
	return clamp((full.x - full.y) / w, 0.0, 1.0);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	building = COLOR;
}

void fragment() {
	float seed = building.r;
	int style = int(building.g * 8.0 + 0.5);
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float grime = noise(world.xz * 0.13 + world.y * 0.07) * 0.6 + noise(world.xz * 0.9 + world.y * 0.5) * 0.4;

	vec3 brick = mix(vec3(0.23, 0.115, 0.08), vec3(0.3, 0.2, 0.14), fract(seed * 7.3));
	vec3 stone = mix(vec3(0.36, 0.32, 0.26), vec3(0.27, 0.26, 0.245), fract(seed * 5.1));
	vec3 wall = style == 0 ? mix(brick, stone, step(0.7, fract(seed * 13.7)))
			: style == 1 ? mix(stone, brick * 1.2, step(0.72, fract(seed * 3.9)))
			: style == 2 ? mix(vec3(0.33, 0.32, 0.3), vec3(0.16, 0.15, 0.145), fract(seed * 9.1))
			: mix(vec3(0.05, 0.06, 0.07), vec3(0.22, 0.23, 0.24), step(0.6, fract(seed * 4.7)));
	wall *= 0.75 + 0.45 * grime;

	if (up.y > 0.5 || style == 4) {
		// Roofs, and the plain blocks on top of them.
		ALBEDO = mix(vec3(0.075), vec3(0.2, 0.19, 0.18), fract(seed * 17.0)) * (0.7 + 0.6 * grime);
		ROUGHNESS = 0.95;
		SPECULAR = 0.2;
	} else {
		vec4 frame = style == 0 ? vec4(0.29, 0.71, 0.24, 0.78)
				: style == 1 ? vec4(0.24, 0.76, 0.2, 0.8)
				: style == 2 ? vec4(0.05, 0.95, 0.3, 0.86)
				: vec4(0.03, 0.97, 0.06, 0.97);
		vec2 cell = floor(UV);
		bool street_level = cell.y < 1.0;
		if (street_level) {
			frame = vec4(0.06, 0.94, 0.08, 0.8);
		}
		vec2 w = max(fwidth(UV), vec2(0.0001));
		float glass = stripe(UV.x, frame.x, frame.y, w.x) * stripe(UV.y, frame.z, frame.w, w.y);
		float near = 1.0 - smoothstep(0.12, 0.5, max(w.x, w.y));

		// Close up: a frame line, a sill, and shade under the lintel.
		vec2 f = fract(UV);
		float bar = stripe(f.y, 0.5 * (frame.z + frame.w) - 0.012, 0.5 * (frame.z + frame.w) + 0.012, w.y);
		if (style < 2) {
			glass *= 1.0 - bar * near * 0.8;
		}
		float lintel = smoothstep(frame.w - 0.14, frame.w, f.y) * near;
		float sill = stripe(UV.y, frame.z - 0.05, frame.z, w.y) * stripe(UV.x, frame.x - 0.03, frame.y + 0.03, w.x);
		wall = mix(wall, wall * 1.35 + 0.02, sill * (style < 2 ? near : 0.0));
		// Bands every few floors on older towers.
		wall *= style == 1 ? 1.0 - 0.18 * stripe(UV.y / 6.0, 0.0, 0.035, w.y / 6.0) : 1.0;

		float chance = hash(cell + floor(seed * 4096.0));
		float late = lit_share * (1.0 - hush);
		float share = mix(late, woken_share, clamp((woken - length(world.xz)) / 450.0, 0.0, 1.0)) * (street_level ? 2.0 : 1.0) * (0.3 + 1.4 * fract(seed * 23.0));
		float lit = mix(share, step(1.0 - share, chance), near);
		if (woken > 0.0 && near < 1.0) {
			// So many windows would make one even glow far off. A few that stand for their neighbors sparkle instead.
			float level = log2(max(max(w.x, w.y) * 2.2, 1.0));
			vec2 fine = floor(UV / exp2(floor(level)));
			vec2 coarse = floor(UV / exp2(floor(level) + 1.0));
			float some = mix(step(1.0 - share, hash(fine + seed * 977.0)), step(1.0 - share, hash(coarse + seed * 977.0)), fract(level));
			lit = mix(mix(share, some, 0.85), lit, near);
		}
		float blind = step(0.55, hash(cell * 1.7 + seed * 311.0)) * step(0.62, f.y) * near * (style < 3 ? 1.0 : 0.0);
		vec3 pane = mix(vec3(0.012, 0.016, 0.022), vec3(0.16, 0.155, 0.145), blind);
		vec3 warm = mix(lit_color, vec3(0.8, 0.9, 1.0), step(0.75, fract(chance * 91.0)));

		ALBEDO = mix(wall, pane * (1.0 - 0.6 * lintel), glass);
		ROUGHNESS = mix(0.92, style == 3 ? 0.06 : 0.14, glass);
		SPECULAR = mix(0.25, style == 3 ? 0.9 : 0.6, glass);
		EMISSION = warm * lit * glass * lit_energy * (0.35 + 0.65 * smoothstep(frame.z, frame.w, f.y) * near + 0.3 * (1.0 - near));
		// Panes are never quite flat, so reflections break up.
		vec3 tilt = vec3(hash(cell + 3.1 + seed) - 0.5, hash(cell + 7.7 + seed) - 0.5, 0.0);
		NORMAL = normalize(NORMAL + tilt * 0.035 * glass * near);
	}
	// The bottoms of streets get little sky.
	float sky = clamp(world.y / 45.0, 0.0, 1.0);
	AO = mix(0.3, 1.0, sky);
	AO_LIGHT_AFFECT = 0.5;
	// Street light spills up the lowest floors.
	EMISSION += ALBEDO * vec3(1.0, 0.66, 0.36) * 0.35 * exp(-world.y / 7.0);
}
