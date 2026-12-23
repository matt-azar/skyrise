shader_type spatial;
// The lighting desk's monitor: an old color tube looking into a tank.
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D picture : source_color, filter_linear, hint_default_black;
uniform float power = 0.0; // 0 off, 1 on.
uniform float wet = 0.0; // Looks at a dry room through water.
uniform vec2 dots = vec2(400.0, 300.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 bent = p * (1.0 + 0.045 * dot(p.yx, p.yx));
	vec2 corner = max(abs(bent) - 0.82, 0.0) / 0.18;
	float edge = 1.0 - smoothstep(0.92, 1.0, length(corner));
	vec2 at = bent * 0.5 + 0.5;
	at += wet * vec2(sin(at.y * 11.0 + TIME * 0.8), cos(at.x * 9.0 + TIME * 0.6)) * 0.006;
	vec3 color = vec3(texture(picture, at + vec2(0.0015, 0.0)).r, texture(picture, at).g, texture(picture, at - vec2(0.0015, 0.0)).b);
	color = mix(color, (color * 0.7 + 0.03) * vec3(0.25, 0.85, 0.75) + vec3(0.0, 0.03, 0.035), wet);
	color = pow(color, vec3(0.9)) * 1.25;
	color *= 0.86 + 0.14 * sin(at.y * dots.y * PI);
	color *= 0.96 + 0.08 * smoothstep(0.0, 0.08, fract(at.y * 0.6 - TIME * 0.09));
	color += (hash(floor(at * dots) + fract(TIME) * 91.0) - 0.5) * 0.035;
	color *= 1.0 - 0.35 * dot(p, p) * 0.5;
	vec3 dead = vec3(0.012, 0.02, 0.019) + 0.012 * smoothstep(1.2, 0.0, length(p - vec2(-0.5, -0.6)));
	ALBEDO = mix(dead, color, power) * edge;
}
