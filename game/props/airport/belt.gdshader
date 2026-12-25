shader_type spatial;
// Moving rubber. UV is meters across and along; `gone` is how far it has run.
// kind 0: a walkway's ribbed pallets. 1: a carousel's overlapping scales. 2: a handrail.

uniform int kind = 0;
uniform float gone = 0.0;
uniform float width = 1.0;

float line(float at, float wide) {
	float soft = fwidth(at);
	return 1.0 - smoothstep(wide - soft, wide + soft, abs(at));
}

// Leans the surface as if it rose by these slopes, across and along.
vec3 lean(vec3 up, vec3 view, vec2 at, vec2 slope) {
	vec3 across = cross(dFdy(view), up);
	vec3 along = cross(up, dFdx(view));
	vec3 way_x = across * dFdx(at.x) + along * dFdy(at.x);
	vec3 way_y = across * dFdx(at.y) + along * dFdy(at.y);
	float size = inversesqrt(max(max(dot(way_x, way_x), dot(way_y, way_y)), 1e-20));
	return normalize(up - (way_x * slope.x + way_y * slope.y) * size);
}

void fragment() {
	vec2 at = vec2(UV.x, UV.y - gone);
	vec3 color = vec3(0.045);
	float rough = 0.7;
	vec2 slope = vec2(0.0);
	float seen = 1.0 - smoothstep(0.004, 0.012, fwidth(at.x));
	if (kind == 0) {
		float rib = abs(fract(at.x / 0.017) - 0.5) * 2.0;
		color = mix(vec3(0.17), mix(vec3(0.05), vec3(0.30), smoothstep(0.3, 0.7, rib)), seen);
		float pallet = fract(at.y / 0.4);
		color *= mix(1.0, 0.25, line((pallet - 0.5) * 0.4, 0.004));
		float edge = min(at.x, width - at.x);
		color = mix(color, vec3(0.75, 0.52, 0.03), 1.0 - smoothstep(0.028, 0.03, edge));
		rough = 0.5;
	} else if (kind == 1) {
		// Each crescent plate slopes up to its edge and lies over the next.
		float middle = at.x - width * 0.5;
		float bow = at.y + middle * middle * 0.55;
		float soft = fwidth(bow) * 2.0;
		float scale = fract(bow / 0.36) * 0.36;
		float shade = 1.0 - smoothstep(0.0, 0.055 + soft, scale);
		float lip = smoothstep(0.346 - soft, 0.350, scale) * (1.0 - smoothstep(0.354, 0.36, scale) * 0.6);
		float rubbed = 0.5 + 0.5 * sin(at.x * 31.0 + floor(bow / 0.36) * 2.4) * sin(at.x * 13.0 + 1.7);
		color = vec3(0.060, 0.060, 0.063) + vec3(0.022) * rubbed;
		color *= 1.0 - 0.78 * shade;
		color += vec3(0.10) * lip;
		float hem = min(at.x, width - at.x);
		color *= 0.55 + 0.45 * smoothstep(0.0, 0.05, hem);
		slope.y = mix(0.10, -0.55, lip * (1.0 - smoothstep(0.002, 0.02, soft)));
		slope.x = slope.y * middle * 1.1;
		rough = 0.50 + 0.12 * rubbed;
	} else {
		float mark = fract(at.y / 1.9);
		color = vec3(0.028) + vec3(0.02) * smoothstep(0.01, 0.0, abs(mark - 0.5));
		color += vec3(0.3) * step(abs(mark - 0.5), 0.004) * step(abs(UV.x - width * 0.5), 0.02);
		rough = 0.42;
	}
	ALBEDO = color;
	ROUGHNESS = rough;
	if (slope != vec2(0.0)) {
		NORMAL = lean(NORMAL, VERTEX, at, slope);
	}
}
