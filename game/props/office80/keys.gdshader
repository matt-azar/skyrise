shader_type spatial;
// Keycaps drawn in one go. Each copy picks its words from a sheet of legends.

uniform sampler2D legends : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 grid = vec2(10.0, 8.0);

varying flat float cell;
varying vec2 spot;
varying float top;

void vertex() {
	cell = INSTANCE_CUSTOM.x;
	spot = VERTEX.xz * INSTANCE_CUSTOM.yz;
	top = step(0.8, NORMAL.y);
	if (INSTANCE_CUSTOM.y > 3.0 && VERTEX.y > 0.91) { // A space bar bulges where keys are dished.
		VERTEX.y = 1.0 - VERTEX.z * VERTEX.z * 0.5;
		NORMAL = normalize(vec3(0.0, 1.0, VERTEX.z * 0.9));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.45;
	vec2 at = spot * 1.2 + vec2(0.5, 0.49);
	if (cell >= 0.0 && top > 0.5 && at.x > 0.01 && at.x < 0.99 && at.y > 0.01 && at.y < 0.99) {
		vec2 corner = vec2(mod(cell + 0.1, grid.x) - 0.1, floor((cell + 0.1) / grid.x));
		float ink = textureGrad(legends, (floor(corner + 0.5) + at) / grid, dFdx(at) / grid, dFdy(at) / grid).a;
		float pale = step(0.35, dot(COLOR.rgb, vec3(0.3, 0.6, 0.1)));
		ALBEDO = mix(ALBEDO, mix(vec3(0.85, 0.8, 0.68), vec3(0.03, 0.025, 0.02), pale), ink);
	}
}
