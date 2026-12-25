shader_type canvas_item;
// The ground glass at the back of the studio camera, under the cloth: the room upside down
// and the wrong way round, dim toward the corners, and only sharp when it is in focus.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float tall = 0.86; // The glass, as a share of the screen's height.
uniform float shape = 1.25;
uniform float blur = 0.0;
uniform float open = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float aspect = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	vec2 half_size = vec2(tall * shape / aspect, tall) * 0.5;
	vec2 p = (SCREEN_UV - 0.5) / half_size;
	vec2 flipped = 1.0 - SCREEN_UV;
	vec3 c = vec3(0.0);
	for (int i = 0; i < 16; i++) {
		float a = float(i) * 2.39996;
		vec2 off = vec2(cos(a) / aspect, sin(a)) * sqrt((float(i) + 0.5) / 16.0) * blur * 0.03;
		c += textureLod(screen, flipped + off, blur * 2.0).rgb;
	}
	c /= 16.0;
	float corner = 1.0 - 0.42 * dot(p, p);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.6, 0.1))), 0.2) * vec3(0.93, 1.0, 0.96) * corner;
	c *= 0.93 + 0.12 * hash(floor(SCREEN_UV / SCREEN_PIXEL_SIZE / 1.5));
	// Pencil lines on the glass.
	vec2 grid = abs(fract(p * vec2(2.5, 2.0) + vec2(0.5, 0.0)) - 0.5);
	float lines = smoothstep(0.006, 0.002, min(grid.x, grid.y * 1.2));
	c *= 1.0 - 0.4 * lines;
	vec2 edge = smoothstep(vec2(1.0), vec2(0.994), abs(p));
	float in_glass = edge.x * edge.y;
	// Folds of the dark cloth around it.
	float folds = 0.012 + 0.012 * sin(SCREEN_UV.x * 40.0 + sin(SCREEN_UV.y * 7.0) * 3.0) * smoothstep(1.0, 1.9, max(abs(p.x), abs(p.y)));
	COLOR = vec4(mix(vec3(folds, folds * 0.95, folds * 1.1), c, in_glass) * open, 1.0);
}
