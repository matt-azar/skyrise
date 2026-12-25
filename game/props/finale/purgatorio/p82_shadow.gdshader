shader_type spatial;
// Shadows of clouds that pass over the mountain and the sea.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 sun = vec3(0.74, 0.60, 0.40);
uniform vec3 color : source_color = vec3(0.05, 0.09, 0.17);
uniform float strength = 0.5;
uniform float wide = 900.0;
uniform float ends = 100000.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = (at.xz - sun.xz / sun.y * at.y) / wide + TIME * vec2(-0.0042, 0.0016);
	float cloud = texture(clouds, p).g * 0.62 + texture(clouds, p * 2.3 + 0.4).g * 0.26 + texture(clouds, p * 0.31).r * 0.34;
	float shade = smoothstep(0.50, 0.68, cloud);
	ALBEDO = color;
	ALPHA = shade * strength * smoothstep(ends, ends * 0.4, length(at.xz));
}
