// What the greenhouse's plants share. GreenhouseFoliage paints the points and
// says in UV2.x which pattern a leaf has and in UV2.y how fine it is. UV runs
// from -1 to 1 across a leaf and from 0 to 1 along it, so veins stay sharp
// however few triangles the leaf has.

uniform float gloss : hint_range(0.0, 1.0) = 0.45;
uniform float sway = 1.0;
uniform float glow = 0.0;

varying flat vec2 mark;
varying vec3 rest;

float dice(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

float cloud(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(dice(cell), dice(floor(cell + vec2(1, 0) + 0.5)), part.x),
			mix(dice(floor(cell + vec2(0, 1) + 0.5)), dice(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

float cloud3(vec3 at) {
	float low = floor(at.y);
	float part = fract(at.y);
	part = part * part * (3.0 - 2.0 * part);
	return mix(cloud(at.xz + low * 17.3), cloud(at.xz + (low + 1.0) * 17.3), part);
}

// 1 on whole numbers of `at`, fading out over `width`, and flat when far away.
float line(float at, float width) {
	float blur = fwidth(at);
	float off = abs(fract(at + 0.5) - 0.5);
	return (1.0 - smoothstep(width, width + max(blur, 0.02) * 1.5, off)) * (1.0 - smoothstep(0.25, 0.6, blur));
}

vec3 bumped(vec3 normal, vec3 at, float height) {
	vec3 across = dFdx(at);
	vec3 down = dFdy(at);
	vec3 one = cross(down, normal);
	vec3 two = cross(normal, across);
	float size = dot(across, one);
	vec3 slope = sign(size) * (dFdx(height) * one + dFdy(height) * two);
	return normalize(max(abs(size), 1e-12) * normal - slope);
}

// How far inside the leaf a point is, for shapes cut out of it. Above 0.5 stays.
float shape_of(int style, float fine, vec2 uv) {
	float side = abs(uv.x);
	if (style == 11 || style == 12) { // Fern
		float at = uv.y * fine - side * 0.8;
		float blur = fwidth(uv.y * fine) + 0.001;
		float wide = 0.92 * sqrt(max(1.0 - side * side, 0.0));
		if (style == 12) {
			wide *= 0.62 + 0.38 * abs(sin(side * 26.0));
		}
		float inside = wide - abs(fract(at) - 0.5) * 2.0;
		inside = max(inside, (0.05 - side) * 8.0);
		return mix(clamp(inside / blur * 0.6 + 0.5, 0.0, 1.0), step(side, 0.8), smoothstep(0.45, 0.9, blur));
	}
	if (style == 10) { // Monstera
		float at = uv.y * fine - side * 0.9;
		float off = abs(fract(at) - 0.5);
		float gap = 0.17 * smoothstep(0.40, 0.62, side) * smoothstep(0.1, 0.2, uv.y) * smoothstep(1.0, 0.86, uv.y);
		vec2 hole = vec2((side - 0.24) / 0.085, off / 0.13);
		float inside = min(gap > 0.001 ? off - gap : 1.0, uv.y > 0.2 && uv.y < 0.8 ? (length(hole) - 1.0) * 0.1 : 1.0);
		return clamp(inside / (fwidth(at) + 0.001) + 0.5, 0.0, 1.0);
	}
	if (style == 15) { // Banana, torn by its own weight
		float at = uv.y * fine - side * 0.35;
		float torn = step(0.62, dice(vec2(floor(at), sign(uv.x) + fine)));
		float gap = torn * 0.2 * smoothstep(0.15, 1.0, side);
		return clamp((abs(fract(at) - 0.5) - gap) / (fwidth(at) + 0.001) + 0.5 + step(gap, 0.001), 0.0, 1.0);
	}
	if (style == 16) { // Toothed edge
		float tooth = 0.09 * fract(uv.y * fine * 3.0) * smoothstep(0.0, 0.1, uv.y);
		return clamp((1.0 - tooth - side) / (fwidth(side) + 0.001) + 0.5, 0.0, 1.0);
	}
	if (style == 17) { // Deep round lobes
		float at = uv.y * fine - side * 1.1;
		float round_end = sqrt(max(1.0 - pow(max(side - 0.5, 0.0) * 2.0, 2.0), 0.0));
		float wide = mix(1.1, 0.74 * round_end, smoothstep(0.2, 0.4, side));
		return clamp((wide - abs(fract(at) - 0.5) * 2.0) / (fwidth(at) * 2.0 + 0.001) + 0.5, 0.0, 1.0);
	}
	if (style == 13) { // Small flower
		float far = length(uv);
		float turn = abs(cos(atan(uv.y, uv.x) * fine * 0.5));
		return clamp((mix(0.42, 1.0, sqrt(turn)) - far) / (fwidth(far) + 0.001) + 0.5, 0.0, 1.0);
	}
	if (style == 14) { // Maidenhair leaflet, a little fan
		float turn = atan(uv.x * 0.75, uv.y + 0.05);
		float edge = 0.93 - 0.07 * cos(turn * 11.0);
		float far = length(vec2(uv.x * 0.75, uv.y));
		return clamp(min(edge - far, 1.05 - abs(turn)) / (fwidth(far) + 0.001) + 0.5, 0.0, 1.0);
	}
	return 1.0;
}

// Paints the pattern and returns how high the surface stands, in meters.
float pattern(int style, float fine, vec2 uv, vec3 at_rest, bool front, inout vec3 paint) {
	float side = abs(uv.x);
	float middle = 1.0 - smoothstep(0.02, 0.05 + fwidth(uv.x), side);
	float height = -middle * 0.0012;
	if (style == 1 || style == 10 || style == 15 || style == 16) { // Side veins
		float at = uv.y * fine - side * (style == 15 ? 0.35 : style == 10 ? 0.9 : 1.3);
		float vein = max(line(at, 0.03) * (1.0 - side * 0.6), middle);
		paint = mix(paint, paint * 1.45 + 0.012, vein * 0.55);
		paint *= 0.94 + 0.12 * cloud(uv * vec2(5, 9) + fine);
		height -= (0.5 + 0.5 * cos(at * TAU)) * 0.0011;
	} else if (style == 2) { // Long veins, as on lilies and grass
		paint *= 0.9 + 0.2 * line(uv.x * fine, 0.12);
		height += cos(uv.x * fine * TAU) * 0.0002;
	} else if (style == 3) { // Calathea
		float at = uv.y * fine - side * 1.5;
		float off = abs(fract(at) - 0.5) * 2.0;
		float longer = step(0.5, fract(floor(at) * 0.5)) * 0.24;
		float blotch = smoothstep(0.1, -0.1, off - 0.85 * sqrt(max(1.0 - pow((side - 0.34) / (0.32 + longer), 2.0), 0.0)));
		float rim = smoothstep(0.86, 0.94, side);
		if (front) {
			paint = mix(paint * 1.3 + vec3(0.03, 0.05, 0.02), paint * vec3(0.22, 0.3, 0.26), max(blotch, rim));
			paint = mix(paint, vec3(0.32, 0.42, 0.18), middle * 0.7);
		} else {
			paint = vec3(0.13, 0.03, 0.055);
		}
		height -= (0.5 + 0.5 * cos(at * TAU)) * 0.0007;
	} else if (style == 4) { // Silver spots, wine red below
		vec2 grid = uv * vec2(fine * 0.5, fine) + vec2(0.0, side * -1.5);
		vec2 cell = floor(grid);
		vec2 off = fract(grid) - 0.5 - (vec2(dice(cell), dice(cell + 7.0)) - 0.5) * 0.5;
		float size = 0.1 + 0.2 * dice(cell + 3.0);
		float spot = (1.0 - smoothstep(size, size + 0.06 + fwidth(grid.y), length(off))) * smoothstep(0.96, 0.85, side);
		paint = front ? mix(paint, vec3(0.62, 0.68, 0.62), spot * 0.9) : vec3(0.22, 0.035, 0.04);
		paint = mix(paint, paint * 1.6 + 0.02, middle * 0.5);
		height -= (0.5 + 0.5 * cos((uv.y * 7.0 - side * 2.4) * TAU)) * 0.0009;
	} else if (style == 5) { // Hosta, with a cream edge
		float rib = line(uv.x * 6.0, 0.05);
		float edge = smoothstep(0.7, 0.76, side + 0.16 * (cloud(vec2(uv.y * 9.0 + fine, uv.x * 3.0)) - 0.5));
		paint = mix(paint, vec3(0.62, 0.62, 0.34), edge);
		paint *= 1.0 - rib * 0.22;
		height += cos(uv.x * 6.0 * TAU) * -0.001;
	} else if (style == 6) { // Dark freckles
		vec2 grid = vec2(uv.x * fine * 0.5, uv.y * fine);
		vec2 off = fract(grid) - 0.5 - (vec2(dice(floor(grid)), dice(floor(grid) + 5.0)) - 0.5) * 0.4;
		float spot = 1.0 - smoothstep(0.16, 0.24 + fwidth(grid.y), length(off));
		paint = mix(paint, vec3(0.16, 0.012, 0.045), spot * 0.85);
	} else if (style == 7) { // Silver bands
		float band = smoothstep(0.15, 0.75, sin(uv.y * fine * TAU + cloud(uv * vec2(4, 14)) * 2.2));
		paint = mix(paint, vec3(0.42, 0.47, 0.42), band * (front ? 0.35 : 0.75));
		height += cos(uv.x * 3.0 * TAU) * 0.0002;
	} else if (style == 8) { // Croton, painted along its veins
		float at = uv.y * fine - side * 1.0;
		float vein = max(line(at, 0.06 + 0.1 * cloud(uv * 3.0 + fine)), 1.0 - smoothstep(0.05, 0.13, side));
		vec3 hot = mix(vec3(0.8, 0.42, 0.03), vec3(0.62, 0.05, 0.03), smoothstep(0.3, 0.9, uv.y + 0.4 * (cloud(uv * 4.0) - 0.5)));
		paint = mix(paint, hot, vein * 0.95);
		height -= (0.5 + 0.5 * cos(at * TAU)) * 0.0007;
	} else if (style == 9) { // Pitcher, with a net of red veins
		float at = uv.x * fine + (cloud(uv * vec2(7, 9)) - 0.5) * 0.9;
		float net = max(line(at, 0.05), line(uv.y * fine * 1.2 + cloud(uv.yx * vec2(6, 12)) * 1.6, 0.04) * 0.6);
		paint = mix(paint, vec3(0.3, 0.02, 0.03), net * smoothstep(0.45, 0.95, uv.y) * 0.9);
	} else if (style == 11 || style == 12) { // Fern
		float at = uv.y * fine - side * 0.8;
		float off = abs(fract(at) - 0.5) * 2.0;
		paint *= 0.72 + 0.4 * (1.0 - off) + 0.12 * (dice(vec2(floor(at), sign(uv.x))) - 0.5);
		paint = mix(paint, vec3(0.13, 0.1, 0.045), 1.0 - smoothstep(0.02, 0.05, side));
		height += (1.0 - off * off) * 0.0014;
	} else if (style == 13) { // Small flower
		float far = length(uv);
		float turn = abs(cos(atan(uv.y, uv.x) * fine * 0.5));
		paint *= mix(0.72, 1.06, smoothstep(0.0, 0.7, turn)) * mix(0.75, 1.0, smoothstep(0.0, 0.5, far));
		paint = mix(paint, vec3(0.6, 0.5, 0.16), 1.0 - smoothstep(0.1, 0.17, far));
	} else if (style == 14) {
		paint *= 0.88 + 0.2 * uv.y + 0.08 * cos(atan(uv.x, uv.y + 0.05) * 22.0);
		height = 0.0;
	} else if (style == 17) { // Felt
		paint *= 0.86 + 0.2 * cloud(uv * vec2(9, 30));
		height *= 1.6;
	} else if (style == 18) { // Moss and other rough skins, or bark if `fine` is negative
		vec3 grain = at_rest * abs(fine) * (fine < 0.0 ? vec3(1.0, 0.22, 1.0) : vec3(1.0));
		float rough = cloud3(grain) * 0.6 + cloud3(grain * 2.7) * 0.4;
		paint *= 0.5 + rough;
		height = rough * 1.3 / abs(fine);
	} else if (style == 22) { // Worn stone and clay
		float worn = cloud3(at_rest * fine) * 0.5 + cloud3(at_rest * fine * 3.1) * 0.3 + cloud3(at_rest * fine * 9.0) * 0.2;
		paint *= 0.62 + 0.76 * worn;
		height = worn * 0.07 / fine;
	} else if (style == 19) { // A pale stripe down the middle
		float stripe = 1.0 - smoothstep(0.3, 0.42, side + 0.1 * cloud(vec2(uv.x * 5.0, uv.y * 3.0)));
		paint = mix(paint, vec3(0.62, 0.66, 0.4), stripe);
		height = -(1.0 - side) * 0.001;
	} else if (style == 20) { // Marbled gold, for pothos
		float gold = smoothstep(0.56, 0.66, cloud(uv * vec2(3.0, 6.0) + fine) * 0.65 + cloud(uv * vec2(9.0, 5.0) - fine) * 0.35);
		paint = mix(paint, vec3(0.5, 0.52, 0.16), gold * 0.85);
		paint = mix(paint, paint * 1.4 + 0.01, middle * 0.5);
	} else if (style == 21) { // Pale flecks, for aloe and living stones
		vec2 grid = uv * vec2(4.0, fine);
		vec2 off = fract(grid) - 0.5 - (vec2(dice(floor(grid)), dice(floor(grid) + 9.0)) - 0.5) * 0.5;
		float fleck = 1.0 - smoothstep(0.1, 0.2 + fwidth(grid.y) * 0.5, length(off * vec2(1.4, 0.8)));
		paint = mix(paint, vec3(0.5, 0.58, 0.45), fleck * 0.45);
		height = 0.0;
	} else {
		height = 0.0;
	}
	return height;
}

void vertex() {
	mark = UV2;
	rest = VERTEX;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float beat = TIME * 0.9 + at.x * 0.7 + at.z * 0.9;
	vec3 push = vec3(sin(beat) + 0.4 * sin(beat * 2.3 + at.y), 0.3 * sin(beat * 1.7), cos(beat * 0.8));
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * push) * COLOR.a * sway * 0.03;
}

void fragment() {
	int style = int(mark.x + 0.5);
#ifdef CUT
	if (style >= 10 && style <= 17 && shape_of(style, mark.y, UV) < 0.5) {
		discard;
	}
#endif
	vec3 paint = pow(COLOR.rgb, vec3(2.2)) * (FRONT_FACING ? 1.0 : 1.12);
	if (style > 0) {
		float height = pattern(style, mark.y, UV, rest, FRONT_FACING, paint);
		float near = 1.0 - smoothstep(2.0, 5.0, -VERTEX.z);
		if (near > 0.0) {
			NORMAL = bumped(NORMAL, VERTEX, (FRONT_FACING ? height : -height) * near);
		}
	}
	ALBEDO = paint;
	ROUGHNESS = 1.0 - gloss * (FRONT_FACING ? 1.0 : 0.6);
	SPECULAR = 0.4;
	BACKLIGHT = ALBEDO * 0.5;
	EMISSION = ALBEDO * glow;
}
