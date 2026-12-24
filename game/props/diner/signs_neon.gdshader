shader_type spatial;
render_mode unshaded, shadows_disabled;
// Every tube and bulb of a sign, drawn at once. The color is in the points. UV.x says when a
// tube lights if it runs (0 to 1), or is below 0 if it stays lit. Unlit, it is milky glass.
instance uniform float power = 1.0;
instance uniform float speed = 0.9;
varying float lit;

void vertex() {
	lit = power * (UV.x < 0.0 ? 1.0 : mix(0.06, 1.0, step(fract(UV.x - TIME * speed), 0.5)));
}

void fragment() {
	float middle = pow(clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 2.0);
	vec3 on = mix(COLOR.rgb * 1.5, mix(COLOR.rgb, vec3(1.0, 0.93, 0.88), 0.5) * 2.1, middle);
	vec3 off = mix(vec3(0.10), vec3(0.24), middle) * mix(vec3(1.0), COLOR.rgb, 0.35);
	ALBEDO = mix(off, on, lit);
}
