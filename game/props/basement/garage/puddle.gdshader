shader_type spatial;
// Standing water, with a ring now and then from the drip above it.
render_mode depth_draw_never, shadows_disabled;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
varying vec3 world;
varying vec2 spot;

void vertex() {
	spot = VERTEX.xz / vec2(1.3, 1.0); // The prop is 2.6 by 2 m.
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = spot;
	float r = length(p);
	float shore = 0.8 + (texture(grain, world.xz * 0.16).g - 0.5) * 0.75;
	float water = smoothstep(shore, shore - 0.09, r);
	float beat = fract(TIME * 0.31 + world.x * 0.37);
	float ring = r * 1.6 - beat * 1.6;
	float wave = sin(ring * 40.0) * exp(-abs(ring) * 14.0) * (1.0 - beat) * step(0.0, beat);
	vec2 way = r > 0.001 ? p / r : vec2(0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(way.x * wave * 0.22, 1.0, way.y * wave * 0.22, 0.0)).xyz);
	ALBEDO = vec3(0.012, 0.013, 0.012);
	ROUGHNESS = 0.02;
	SPECULAR = 0.75;
	ALPHA = water * 0.78;
}
