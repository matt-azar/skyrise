// The surface of carved figures: tool marks, pores, cracks, veins, dirt, wear and patina, and which way each place is
// open. A level with a shader of its own for its people can use it too: include it, call figure_open() in vertex() and
// figure_carving() in fragment(), and give the material its two pictures with FinaleFigures.carve(material).
// Everything is fixed to the figure itself, so nothing swims when it moves.
// Give that shader no uniform with the name of a local variable in here, such as `stain`: Godot mixes them up, and the
// figure shows as a flat shape of one color.
#include "finale_detail.gdshaderinc"

uniform sampler2D figure_tool : hint_default_black, repeat_enable, filter_linear_mipmap;
uniform sampler2D figure_worn : hint_default_black, repeat_enable, filter_linear_mipmap;
uniform float marks : hint_range(0.0, 1.0) = 0.65; // Left by the chisel and the rasp.
uniform float pits : hint_range(0.0, 1.0) = 0.55; // Pores, pits and cracks.
uniform float wear : hint_range(0.0, 1.0) = 0.4; // Raised places are rubbed bright.
uniform float grime : hint_range(0.0, 1.0) = 0.75; // Dirt in the hollows.
uniform vec4 dust : source_color = vec4(0.5, 0.48, 0.44, 0.15); // What lies on whatever faces up. Alpha is how much.
uniform vec4 patina : source_color = vec4(0.2, 0.36, 0.3, 0.0); // Runs down and gathers in hollows, on bronze.
uniform float cut_size = 0.5; // How wide the picture of the marks is, in meters of the figure.

// Which way a place is open to its surroundings, and in w how raised (above 0) or hollow it is.
vec4 figure_open(vec3 normal, vec2 packed_way, vec2 packed_shape) {
	vec2 flat_ = packed_way * 2.0 - 1.0;
	float r = length(flat_);
	if (r > 1.04) { // Not a figure of ours, which has none of this.
		return vec4(normal, 0.0);
	}
	float a = r * PI;
	vec2 way = flat_ / max(r, 0.0001) * sin(a);
	return vec4(way.x, cos(a), way.y, packed_shape.x * 2.0 - 1.0);
}

// Only the sides that show are read. Below High those that hardly show are left out too. The answer is the same for
// all four pixels that a card shades together, so that it still knows how far away the picture is.
vec4 figure_three(sampler2D from, vec3 p, vec3 w) {
	bvec3 sides = greaterThan(w + fwidth(w), vec3(0.0));
	vec4 sum = vec4(0.0);
	if (sides.x) {
		sum += texture(from, p.zy) * w.x;
	}
	if (sides.y) {
		sum += texture(from, p.xz) * w.y;
	}
	if (sides.z) {
		sum += texture(from, p.xy) * w.z;
	}
	return sum;
}

// The same, and how the marks bend the surface.
vec4 figure_bend(sampler2D from, vec3 p, vec3 w, inout vec3 bent, float strong) {
	bvec3 sides = greaterThan(w + fwidth(w), vec3(0.0));
	vec4 sum = vec4(0.0);
	vec3 way = vec3(0.0);
	if (sides.x) {
		vec4 x = texture(from, p.zy);
		way += vec3(0.0, x.g - 0.5, x.r - 0.5) * w.x;
		sum += x * w.x;
	}
	if (sides.y) {
		vec4 y = texture(from, p.xz);
		way += vec3(y.r - 0.5, 0.0, y.g - 0.5) * w.y;
		sum += y * w.y;
	}
	if (sides.z) {
		vec4 z = texture(from, p.xy);
		way += vec3(z.r - 0.5, z.g - 0.5, 0.0) * w.z;
		sum += z * w.z;
	}
	bent += way * 2.0 * strong;
	return sum;
}

// `p`, `normal` and `up` are in the figure's own space, and `shape` is w of figure_open(). `seed` makes one of many
// differ. Gives the color, and changes the normal and `gloss`, which is how much of its polish a place still has.
vec3 figure_carving(vec3 color, float veins, float openness, float shape, vec3 p, vec3 up, float far, float seed, inout vec3 normal, inout float gloss, inout float metal) {
	vec3 w = pow(abs(normal), vec3(4.0));
	w /= w.x + w.y + w.z;
	w = max(w - mix(0.12, 0.0, finale_detail), vec3(0.0));
	w /= w.x + w.y + w.z;
	vec3 q = p + vec3(seed * 7.3, seed * 3.1, seed * 5.7);
	float stain = figure_three(figure_tool, q * vec3(0.55, 0.4, 0.55), w).a;
	vec3 bent = normal;
	vec4 cut = vec4(0.5, 0.5, 0.8, stain);
	vec4 worn = vec4(0.5, 0.5, 1.0, 0.1);
	float raised = max(shape, 0.0);
	float hollow = max(-shape, 0.0);
	float reach = mix(0.45, 1.0, finale_detail); // How far off the marks still show.
	if (far < 16.0 * reach) {
		float near = smoothstep(16.0, 7.0, far / reach);
		// Some places were finished smooth, and in the hollows the tool still shows.
		float rough = marks * (0.25 + 0.75 * smoothstep(0.35, 0.7, stain + hollow * 0.4 - raised * 0.3)) * near;
		cut = figure_bend(figure_tool, q / cut_size, w, bent, rough * 1.1);
		worn = figure_bend(figure_worn, q / (cut_size * 1.3) + 0.31, w, bent, pits * near * 1.2);
		color *= mix(1.0, 0.72 + 0.36 * cut.b, rough);
		color *= mix(1.0, 0.35 + 0.65 * worn.b, min(pits * near * 1.4, 1.0));
		color *= mix(vec3(1.0), vec3(0.45, 0.44, 0.47), worn.a * veins * near);
		// Edges are chipped here and there.
		float chip = smoothstep(0.42, 0.62, raised * (0.5 + stain) + (0.5 - cut.a) * 0.5) * pits * near;
		bent += (cut.rgb - 0.5) * chip * 0.8;
		color *= 1.0 + chip * 0.25;
	}
	normal = normalize(bent);
	color *= mix(0.6, 1.25, stain);
	color *= mix(vec3(1.0), vec3(0.30, 0.26, 0.22), clamp(grime * (hollow * 1.1 + (1.0 - openness) * 0.75 + (stain - 0.6) * 0.35), 0.0, 0.92));
	color *= 1.0 + wear * raised * 0.7;
	gloss = clamp(1.0 - hollow - (1.0 - openness) * 0.6, 0.0, 1.0) * mix(1.0, worn.b, pits);
	if (patina.a > 0.0) {
		float run = figure_three(figure_tool, q * vec3(1.3, 0.3, 1.3), w).a; // Streaks, as the rain left them.
		float green = patina.a * smoothstep(0.3, 0.95, run * 0.55 + stain * 0.45 + hollow * 0.9 - raised * 0.7 + max(dot(normal, up), 0.0) * 0.12);
		color = mix(color, patina.rgb * (0.6 + 0.7 * cut.a), green);
		metal *= 1.0 - green * 0.85;
		gloss *= 1.0 - green * 0.8;
	}
	float lies = dust.a * smoothstep(0.35, 0.95, dot(normal, up) + (stain - 0.5) * 0.7) * openness;
	color = mix(color, dust.rgb * (0.75 + 0.5 * cut.a), lies);
	gloss *= 1.0 - lies;
	return color;
}

// All of it for a shader with light of its own. `turn` is mat3(MODEL_MATRIX) as vertex() has it: in fragment() a crowd's
// lacks the turn of each. Bends `normal`, which is in the world. Beyond 24 m nothing is read, and on Low beyond 11 m.
vec3 figure_worked(vec3 color, vec3 p, vec3 own_normal, mat3 turn, float openness, float shape, float far, float seed, inout vec3 normal, out float gloss) {
	gloss = openness;
	vec3 plain = color * mix(0.5, 0.95, openness);
	float reach = mix(0.45, 1.0, finale_detail);
	if (far > 24.0 * reach) {
		return plain;
	}
	float none = 0.0; // Not `metal`: a shader's own uniform may be named so.
	vec3 way = own_normal;
	vec3 made = figure_carving(color, 0.0, openness, shape, p, normalize(transpose(turn) * vec3(0.0, 1.0, 0.0)), far, seed, way, gloss, none);
	normal = normalize(normal + turn * (way - own_normal) / max(length(turn[1]), 0.001));
	return mix(made, plain, smoothstep(15.0, 24.0, far / reach));
}

// Cloth has two sides, and only one is kept in its points. This gives the way for the side that is seen.
vec3 figure_side(vec3 open_way, vec3 normal) {
	vec3 way = open_way / max(length(open_way), 0.001);
	return way - 2.0 * normal * min(dot(way, normal), 0.0);
}

// How much of a light reaches a place past the rest of the figure.
float figure_reached(vec3 open_way, float openness, vec3 way) {
	float edge = sqrt(1.0 - clamp(openness, 0.0, 1.0));
	return smoothstep(edge - 0.55, edge + 0.25, dot(open_way, way));
}
