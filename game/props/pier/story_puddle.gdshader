shader_type spatial;
render_mode blend_mix, shadows_disabled;
// Rain on the boards, with rings when a drop falls in. It mirrors the painted sky
// over it, or the dusk where the view is too flat to reach the ceiling.
uniform sampler2D sky : source_color, repeat_enable, filter_linear_mipmap;
uniform float ceiling = 3.75;
uniform float seed = 0.0;
uniform float drop_time = -100.0;
uniform float now = 0.0;

float lump(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.9, 78.2)), dot(i + vec2(1, 0), vec2(12.9, 78.2)), dot(i + vec2(0, 1), vec2(12.9, 78.2)), dot(i + vec2(1, 1), vec2(12.9, 78.2)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float edge = 1.0 - length(at) - (lump(at * 2.6 + seed) * 0.6 + lump(at * 7.0 + seed * 3.0) * 0.22) * 0.72;
	float wet = smoothstep(0.0, 0.05, edge);
	float damp = smoothstep(-0.14, 0.03, edge);
	float since = now - drop_time;
	float away = length(at - vec2(0.1, -0.05));
	float ring = sin((away - since * 0.55) * 70.0) * exp(-abs(away - since * 0.55) * 14.0) * exp(-since * 1.6) * step(0.0, since);
	vec2 tilt = normalize(at + 0.0001) * ring * 0.35 + (vec2(lump(at * 5.0 + TIME * 0.3), lump(at * 5.0 + 9.0 - TIME * 0.25)) - 0.5) * 0.02;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tilt.x, 0.0, tilt.y, 0.0)).xyz * wet);
	vec3 way = reflect(-VIEW, NORMAL);
	way = (INV_VIEW_MATRIX * vec4(way, 0.0)).xyz;
	vec3 here = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = ceiling / max(way.y, 0.04);
	vec3 seen = texture(sky, (here + way * far).xz * 0.25).rgb * exp(-far * 0.045);
	seen = mix(vec3(0.05, 0.075, 0.13), seen, smoothstep(0.05, 0.3, way.y));
	float glance = 0.3 + 0.7 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = seen * glance * wet * 0.55;
	ALBEDO = vec3(0.035, 0.032, 0.028);
	ROUGHNESS = mix(0.6, 0.03, wet);
	SPECULAR = mix(0.2, 0.9, wet);
	ALPHA = mix(damp * 0.5, 0.9, wet);
}
