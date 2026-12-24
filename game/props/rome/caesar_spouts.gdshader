shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_opaque;
// Thin jets of water. Every copy of the mesh is a tube of height 1, bent here along its fall.
// INSTANCE_CUSTOM is the speed it leaves with, and how long it falls, in seconds.
uniform vec3 water : source_color = vec3(0.55, 0.68, 0.74);
uniform vec3 blood : source_color = vec3(0.5, 0.0, 0.015);
uniform float clock = 0.0;
uniform float run = 1.0; // How far the jets reach.
uniform float red = 0.0; // How far the color has come, from the mouth of the jet to the pool.
uniform float girth = 0.008;
uniform float glow = 0.0;
varying float along;
varying float which;

void vertex() {
	along = VERTEX.y;
	which = float(INSTANCE_ID);
	float t = along * INSTANCE_CUSTOM.w * min(run * (0.8 + 0.4 * fract(which * 0.37)), 1.0);
	vec3 speed = INSTANCE_CUSTOM.xyz * (0.55 + 0.45 * run) * (1.0 + 0.03 * sin(clock * 3.0 + which));
	vec3 middle = speed * t + vec3(0.0, -4.9, 0.0) * t * t;
	vec3 way = normalize(speed + vec3(0.0, -9.8, 0.0) * t + vec3(0.0001));
	vec3 side = normalize(cross(way, vec3(0.31, 0.2, 0.93)));
	vec3 up = cross(side, way);
	float thick = girth * (0.7 + 0.9 * along) * (1.0 + 0.35 * sin(along * 30.0 - clock * 14.0 + which * 1.7)) * step(0.02, run);
	vec2 round = VERTEX.xz * 2.0;
	NORMAL = normalize(side * round.x + up * round.y);
	VERTEX = middle + (side * round.x + up * round.y) * thick;
}

void fragment() {
	float is_red = smoothstep(along - 0.12, along + 0.12, red * 1.3 - 0.15);
	float beads = 0.62 + 0.38 * sin(along * 46.0 - clock * 17.0 + which * 2.3);
	vec3 color = mix(water, blood, is_red);
	ALBEDO = color;
	EMISSION = color * glow * (0.5 + beads);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
	ALPHA = clamp(mix(0.34, 0.86, is_red) + beads * 0.2, 0.0, 1.0) * (1.0 - 0.35 * along);
}
