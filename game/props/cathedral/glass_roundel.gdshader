shader_type spatial;
render_mode unshaded, shadows_disabled;
// A round window in three rings that turn, with a lamp behind it.

uniform sampler2D painting : source_color, filter_linear_mipmap;
uniform vec3 turned = vec3(0.0); // Radians: the outer ring, the middle one, the heart
uniform float glow = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 0.985) {
		discard;
	}
	float a = r > 0.70 ? turned.x : r > 0.38 ? turned.y : turned.z;
	vec2 q = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * p;
	float lead = min(abs(r - 0.70), abs(r - 0.38));
	ALBEDO = texture(painting, q * 0.5 + 0.5).rgb * glow * smoothstep(0.006, 0.014, lead);
}
