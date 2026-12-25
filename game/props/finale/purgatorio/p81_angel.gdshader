shader_type spatial;
// The angel at the stair, who is light: too bright to be seen well, brightest within, and thin at the wings' ends.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, blend_mix, depth_draw_opaque;

uniform float strength = 0.0;
uniform vec3 color : source_color = vec3(1.0, 0.80, 0.52);

varying vec3 at;
varying float open;

void vertex() {
	at = VERTEX;
	open = COLOR.r;
	float wing = smoothstep(0.35, 2.4, abs(VERTEX.x));
	VERTEX.z += wing * wing * 0.16 * sin(TIME * 0.9 - abs(VERTEX.x) * 0.7);
	VERTEX.y += wing * 0.07 * sin(TIME * 0.9 + 0.8);
	VERTEX.y += 0.03 * sin(TIME * 0.7);
}

void fragment() {
	vec3 normal = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	float edge = 1.0 - clamp(dot(normal, normalize(VIEW)), 0.0, 1.0);
	float form = 0.5 + 0.5 * dot(normalize((INV_VIEW_MATRIX * vec4(normal, 0.0)).xyz), normalize(vec3(0.4, 0.7, 0.45)));
	float near = exp(-length(at - vec3(0.0, 1.35, 0.0)) * 0.42);
	float light = mix(0.75, 2.0, form * open) * (0.55 + 1.0 * near) + pow(abs(edge), 3.0) * 0.6;
	ALBEDO = mix(color, vec3(1.0, 0.95, 0.86), clamp(form * open * 0.8 + near * 0.3, 0.0, 1.0)) * light;
	float hem = smoothstep(-0.40, 0.35, at.y);
	ALPHA = clamp(strength * hem * mix(0.94, 0.5, smoothstep(0.6, 2.7, abs(at.x))), 0.0, 1.0);
}
