shader_type spatial;
render_mode depth_draw_opaque;
// A dish of agar with something growing on it, in a shape from the sheet.

uniform sampler2D shapes : filter_linear_mipmap, repeat_disable; // White where it wants to grow, soft at the edges.
uniform int cell = 0; // Of a sheet of four by four.
uniform float grown = 1.0;
uniform vec4 color : source_color = vec4(0.9, 0.6, 0.3, 1.0);
uniform vec4 agar : source_color = vec4(0.82, 0.62, 0.30, 1.0);
uniform float seed = 0.0;
uniform float pleased = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

// Height of the fur at a point, 0 where there is only agar.
float fur(vec2 uv) {
	vec2 at = clamp((uv - 0.5) * 1.12 + 0.5, 0.004, 0.996);
	at += 0.006 * vec2(noise(uv * 26.0 + seed), noise(uv * 26.0 + seed + 9.0)) - 0.003;
	float want = texture(shapes, (vec2(float(cell % 4), float(cell / 4)) + at) / 4.0).r;
	float need = mix(0.97, 0.42, grown) + 0.2 * (noise(uv * 34.0 + seed * 3.0) - 0.5) - 0.05 * pleased;
	float body = smoothstep(need, need + 0.2, want);
	// A few strays that did not get the message.
	vec2 p = uv * 9.0 + seed;
	vec2 home = floor(p);
	float dot_here = step(0.94, hash(home)) * smoothstep(0.24, 0.1, length(fract(p) - 0.5)) * smoothstep(0.46, 0.4, length(uv - 0.5)) * grown;
	return max(body, dot_here * 0.8);
}

void fragment() {
	vec2 q = UV - 0.5;
	float r = length(q) * 2.0;
	float h = fur(UV);
	float e = 0.006;
	vec2 slope = vec2(fur(UV + vec2(e, 0.0)) - h, fur(UV + vec2(0.0, e)) - h);
	float fuzz = noise(UV * 160.0 + seed);
	vec3 bed = agar.rgb * (0.9 + 0.14 * noise(UV * 7.0 + seed));
	bed *= 1.0 - 0.2 * smoothstep(0.0, 0.5, texture(shapes, (vec2(float(cell % 4), float(cell / 4)) + UV) / 4.0).r) * grown * (1.0 - h);
	vec3 c = mix(bed, color.rgb * (0.72 + 0.42 * h) * (0.86 + 0.28 * fuzz), smoothstep(0.02, 0.35, h));
	c += 0.55 * dot(slope, vec2(0.7, 0.8)) * smoothstep(0.02, 0.3, h);
	c = mix(c, vec3(0.95, 0.96, 0.96), smoothstep(0.94, 0.965, r) * 0.7);
	if (r > 1.0) {
		discard;
	}
	ALBEDO = clamp(c, 0.0, 1.0);
	EMISSION = clamp(c, 0.0, 1.0) * (0.16 + 0.2 * pleased);
	ROUGHNESS = mix(0.18, 0.9, smoothstep(0.02, 0.3, h));
}
