shader_type spatial;
// A plaster clown's head with its face painted on from the front.

uniform sampler2D face : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float wide = 0.27; // Meters the picture covers.

varying vec3 at;
varying vec3 way;

void vertex() {
	at = VERTEX;
	way = NORMAL;
}

void fragment() {
	vec2 spot = vec2(at.x, -at.y) / wide + 0.5;
	vec3 paint = texture(face, spot).rgb;
	vec3 plain = texture(face, vec2(0.08 + 0.1 * fract(at.z * 3.0), spot.y)).rgb * 0.9;
	ALBEDO = mix(plain, paint, smoothstep(0.05, 0.3, way.z));
	ROUGHNESS = 0.7;
}
