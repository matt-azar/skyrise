shader_type spatial;
// The painted garden round the bedroom. Asleep, it sways, its birds leave, and it darkens to its fruit.
uniform sampler2D picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D birds : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec2 across = vec2(0.0, 1.0); // Where this wall starts on the picture, and how much of it there is.
instance uniform float dream = 0.0;
instance uniform float clock = 0.0;

void fragment() {
	vec2 at = vec2(across.x + UV.x * across.y, UV.y);
	float loose = dream * (1.0 - UV.y) * smoothstep(0.84, 0.7, UV.y);
	at.x += loose * (0.012 * sin(at.y * 7.0 + clock * 0.9) + 0.004 * sin(at.y * 23.0 - clock * 1.7 + at.x * 30.0));
	vec3 wall = texture(picture, at).rgb;
	float column = floor(at.x * 8.0);
	float speed = 0.7 + 0.6 * fract(sin(mod(column, 8.0) * 12.9) * 43758.5);
	float high = at.y + dream * dream * speed * 1.6;
	vec4 flock = texture(birds, vec2(at.x, high)) * step(high, 1.0);
	wall = mix(wall, flock.rgb, flock.a);
	ALBEDO = wall;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
