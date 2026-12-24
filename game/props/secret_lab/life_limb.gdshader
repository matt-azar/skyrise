shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// Specimen 9's fronds and tail. UV.y is how far along a point is. The limb starts
// upward and bends toward +Z, evenly by `bend` and more toward its tip by `curl`.

uniform float reach = 0.3;
uniform float bend = 0.4;
uniform float curl = 0.0;
uniform float wag = 0.0;
uniform float open = 1.0;
uniform float glow = 0.1;
uniform vec3 stalk : source_color = vec3(0.3, 0.26, 0.42);
uniform vec3 leaf : source_color = vec3(0.54, 0.48, 0.7);
uniform vec3 light : source_color = vec3(0.76, 0.68, 1.0);

float angle(float s) {
	return bend * s + curl * s * s * s;
}

void vertex() {
	float s = UV.y;
	vec3 at = vec3(0.0);
	float step_ = s / 14.0;
	for (int i = 0; i < 14; i++) {
		float a = angle((float(i) + 0.5) * step_);
		at += vec3(0.0, cos(a), sin(a)) * step_ * reach;
	}
	float a = angle(s);
	mat3 frame = mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, -sin(a), cos(a)), vec3(0.0, cos(a), sin(a)));
	vec3 off = VERTEX;
	off.xy *= mix(1.0, mix(0.14, 1.0, open), COLOR.r);
	VERTEX = at + frame * off;
	VERTEX.x += wag * s * s * reach;
	NORMAL = normalize(frame * NORMAL);
}

void fragment() {
	vec3 paint = mix(stalk, mix(leaf, leaf * 1.5, UV.y * UV.y), COLOR.r);
	ALBEDO = paint * (0.8 + 0.3 * COLOR.b);
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	BACKLIGHT = ALBEDO * 0.35;
	EMISSION = light * (COLOR.g * glow);
}
