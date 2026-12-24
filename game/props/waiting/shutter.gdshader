shader_type spatial;
render_mode cull_disabled;
// Ribbed steel that rolls up into the box above it.

uniform float raised = 0.0;
uniform float tall = 1.15;
varying float height;

void vertex() {
	height = VERTEX.y + tall * 0.5;
}

void fragment() {
	float bottom = raised * tall;
	if (height < bottom) {
		discard;
	}
	float along = (height - bottom) / 0.052;
	float slat = fract(along);
	float bulge = (slat - 0.5) * 2.0;
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	NORMAL = normalize(NORMAL + up * bulge * 0.75);
	float groove = smoothstep(0.0, 0.1, slat) * smoothstep(1.0, 0.92, slat);
	float foot = step(along, 1.0);
	ALBEDO = mix(vec3(0.44, 0.41, 0.35), vec3(0.32, 0.30, 0.26), foot) * mix(0.35, 1.0, groove);
	ROUGHNESS = 0.42;
	METALLIC = 0.25;
}
