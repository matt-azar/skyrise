shader_type spatial;
// Bronze and iron of B15, the hall of files, in the light of its fires. tools/inferno/b15_models.py worked out how much of it reaches each
// point: red, as a root of up to six, green the number of the nearest fire, with which it flickers, blue how light the metal is.

uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 dark : source_color = vec3(0.05);
uniform vec3 bright : source_color = vec3(0.6, 0.4, 0.2);
uniform float rough = 0.4;
uniform float bump = 0.5;
uniform float meters = 1.0;

varying flat float fire;
varying float much;

float flicker(float own) {
	float t = TIME * (0.9 + own * 0.35) + own * 47.0;
	return 0.86 + 0.10 * sin(t * 6.1 + sin(t * 2.3) * 1.7) + 0.07 * sin(t * 11.7 + own * 9.0) + 0.06 * sin(t * 2.1);
}

void vertex() {
	much = COLOR.r * flicker(COLOR.g);
	fire = COLOR.g;
}

void fragment() {
	vec2 uv = UV / meters;
	vec3 grain = texture(picture, uv).rgb;
	vec3 n = texture(bumps, uv).rgb;
	float tone = clamp(COLOR.b, 0.0, 1.0);
	vec3 paint = mix(dark, bright, tone * tone * 0.8 + tone * 0.2) * (0.35 + 1.1 * grain);
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = bump;
	ALBEDO = paint;
	ROUGHNESS = rough;
	METALLIC = 0.35;
	float light = clamp(much, 0.0, 1.0);
	light = light * light * 6.0 + 0.055; // Some of it is everywhere.
	// Red where little arrives and orange close by. Bumps catch it, and what is seen at a slant gleams.
	vec3 color = mix(vec3(1.0, 0.13, 0.025), vec3(1.0, 0.42, 0.13), smoothstep(0.05, 1.8, light));
	float slant = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float catch_ = 1.0 + (n.x + n.y - 1.0) * 1.6;
	EMISSION = 2.0 * color * light * catch_ * (paint * 2.2 + vec3(0.05, 0.035, 0.03) * (0.4 + tone) + slant * 0.10);
}
