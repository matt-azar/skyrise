shader_type spatial;
render_mode blend_mix, depth_draw_never;
// Liquid running down inside a glass pipe: slugs and beads that move along UV.y (meters).

uniform vec4 color : source_color = vec4(0.1, 0.25, 0.8, 1.0);
uniform float running = 1.0; // 0 stands still and empties.
uniform float moved = 0.0; // Meters run so far.
uniform float pitch = 0.07; // Between slugs.
uniform float fill = 0.45; // The part of the pipe that is liquid.
uniform float bubbles = 0.0; // 1 for a column full of rising bubbles.

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float rising(vec2 uv, float columns, float tall, float speed) {
	vec2 p = vec2(uv.x * columns, uv.y / tall);
	float column = floor(p.x);
	p.y -= moved * speed * (0.7 + 0.6 * hash(vec2(column, 3.0)));
	vec2 cell = floor(p);
	vec2 off = fract(p) - 0.5 - (vec2(hash(cell + 7.0), hash(cell + 19.0)) - 0.5) * 0.4;
	float radius = 0.12 + 0.17 * hash(cell);
	float d = length(off);
	return step(0.4, hash(cell + 2.0)) * (smoothstep(radius, radius - 0.07, d) - 0.6 * smoothstep(radius - 0.05, radius - 0.15, d));
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - facing, 2.5);
	vec3 c;
	float a;
	if (bubbles > 0.5) {
		float b = (rising(UV, 7.0, 0.032, 34.0) + 0.7 * rising(UV + vec2(0.31, 0.7), 11.0, 0.02, 60.0)) * running;
		c = color.rgb * mix(1.2, 0.75, facing) + b * 0.5;
		a = 0.82;
	} else {
		float p = (UV.y - moved) / pitch;
		float cell = floor(p);
		float long = fill * (0.6 + 0.8 * hash(vec2(cell, 1.0))) * running;
		float along = fract(p);
		float slug = smoothstep(0.0, 0.05, along) * smoothstep(long + 0.02, long - 0.03, along) * step(0.03, long);
		float ends = smoothstep(0.06, 0.0, abs(along - long)) * step(0.03, long);
		c = mix(vec3(0.75, 0.85, 0.9), color.rgb * mix(1.3, 0.8, facing) + ends * 0.35, slug);
		a = mix(0.1, 0.92, slug);
	}
	ALBEDO = c;
	EMISSION = c * 0.25 * a;
	ROUGHNESS = 0.05;
	ALPHA = clamp(a + rim * 0.35, 0.0, 1.0);
}
