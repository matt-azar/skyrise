shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx, shadows_disabled;
// Still, dark water. The ripples are sums, so nothing has to be simulated or
// read back from the screen. Reflections come from the room's probe.

const int RINGS = 8;

uniform sampler2D waves : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.16, 0.27, 0.2);
uniform vec3 deep : source_color = vec3(0.015, 0.04, 0.035);
uniform float inner = 2.6;
uniform float outer = 3.87;
uniform float night = 0.0;
uniform float fountain = 0.0;
uniform vec4 rings[RINGS]; // x, z, age in seconds, strength.
uniform vec2 jets[4];

varying vec2 place;

void vertex() {
	place = VERTEX.xz;
}

vec2 ring(vec2 from, float age, float strength) {
	float away = length(from);
	float front = age * 0.42;
	float band = exp(-pow((away - front) * 11.0, 2.0)) + 0.5 * exp(-pow((away - front + 0.14) * 13.0, 2.0));
	float fade = strength * exp(-age * 0.95) / (1.0 + away * 1.6);
	return from / max(away, 0.001) * cos((away - front) * 58.0) * band * fade;
}

void fragment() {
	vec2 calm = texture(waves, place * 0.33 + TIME * vec2(0.008, 0.005)).xy
			+ texture(waves, place * 0.61 - TIME * vec2(0.006, 0.011)).xy - 1.0;
	vec2 lean = calm * (0.09 + 0.2 * fountain);
	for (int i = 0; i < RINGS; i++) {
		if (rings[i].w > 0.0) {
			lean += ring(place - rings[i].xy, rings[i].z, rings[i].w);
		}
	}
	if (fountain > 0.01) {
		for (int i = 0; i < 4; i++) {
			vec2 from = place - jets[i];
			float away = length(from);
			lean += from / max(away, 0.01) * sin(away * 46.0 - TIME * 13.0) * exp(-away * 3.2) * 0.42 * fountain;
		}
	}
	vec3 up = normalize(vec3(-lean.x, 1.0, -lean.y));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(up, 0.0)).xyz);
	float grazing = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float r = length(place);
	float middle = smoothstep(0.0, 0.45, min(r - inner, outer - r));
	ALBEDO = mix(shallow, deep, middle * 0.8);
	ALPHA = clamp(mix(0.34, 0.6, middle) + grazing * 0.7, 0.0, 0.97);
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	float glint = pow(clamp(length(lean) * 2.2, 0.0, 1.0), 1.5);
	EMISSION = vec3(0.3, 0.5, 1.0) * night * (0.012 + 0.16 * glint + 0.05 * grazing);
}
