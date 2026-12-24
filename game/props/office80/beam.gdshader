shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// The light between a projector and its screen. UV.y runs from lens to screen.
uniform vec3 tint : source_color = vec3(1.0, 0.9, 0.75);
uniform float level = 0.0;
uniform bool dust = false;
uniform vec3 lens;
uniform vec3 corner_a;
uniform vec3 corner_b;
uniform vec3 corner_c;
uniform vec3 corner_d;
varying float along;
varying float seed;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	along = UV.y;
	seed = 0.0;
	if (dust) {
		// Each mote drifts across the beam on its own slow loop and always faces the camera.
		float id = float(INSTANCE_ID);
		float t = TIME * (0.012 + 0.02 * hash(id + 5.0));
		along = pow(0.03 + 0.95 * fract(hash(id) + t * 0.13), 0.75);
		vec2 across = vec2(fract(hash(id + 1.0) + t * 0.4 + 0.02 * sin(TIME * 0.4 + id)), fract(hash(id + 2.0) - t * 0.25)) * 2.0 - 1.0;
		vec3 far = mix(mix(corner_a, corner_b, across.x * 0.5 + 0.5), mix(corner_c, corner_d, across.x * 0.5 + 0.5), across.y * 0.5 + 0.5);
		vec3 middle = mix(lens, far, along);
		vec4 seen = MODELVIEW_MATRIX * vec4(middle, 1.0);
		seen.xy += VERTEX.xy * (0.6 + 0.9 * hash(id + 3.0));
		POSITION = PROJECTION_MATRIX * seen;
		seed = (1.0 - smoothstep(0.8, 1.0, max(abs(across.x), abs(across.y)))) * (0.35 + 0.65 * abs(sin(TIME * (0.5 + hash(id + 4.0)) + id)));
	} else {
		POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	}
}

void fragment() {
	if (dust) {
		float d = length(UV - 0.5) * 2.0;
		ALBEDO = tint * level * seed * smoothstep(1.0, 0.1, d) * mix(1.4, 0.35, along);
	} else {
		float haze = mix(0.022, 0.0028, pow(along, 0.5));
		ALBEDO = tint * level * haze * smoothstep(1.0, 0.55, along);
	}
}
