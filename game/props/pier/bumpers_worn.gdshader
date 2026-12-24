shader_type spatial;
// Old paint, chrome, rubber and leather on one mesh from PierBumpersMesh. The rust
// stays with the thing as it moves. COLOR.a says whose color a part has: 1 its own,
// 0.5 the car's paint and 0 the car's second color.
uniform sampler2D rust_picture : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D numbers : source_color, filter_linear_mipmap_anisotropic;
instance uniform vec3 paint : source_color = vec3(0.6, 0.55, 0.45);
instance uniform vec3 trim : source_color = vec3(0.75, 0.7, 0.58);
instance uniform float number = -1.0; // Which circle of the numbers' picture, or none.
instance uniform float luck = 0.0; // Moves the rust, so no two are alike.
instance uniform float power = 0.0; // For the lamps.
varying vec3 at;
varying vec3 way;

void vertex() {
	at = VERTEX;
	way = NORMAL;
}

vec3 worn(vec3 p, vec3 n) {
	vec3 share = pow(abs(n), vec3(5.0));
	share /= share.x + share.y + share.z;
	return texture(rust_picture, p.zy).rgb * share.x + texture(rust_picture, p.xz).rgb * share.y + texture(rust_picture, p.xy).rgb * share.z;
}

// Puts one number's circle on the car, `from` its middle.
vec4 circle(vec2 from, float size) {
	vec2 cell = vec2(mod(number, 4.0), floor(number / 4.0));
	vec2 uv = (cell + 0.5 + from / size * 0.47) * vec2(0.25, 0.5);
	return vec4(textureLod(numbers, uv, 0.0).rgb, 1.0 - smoothstep(size - 0.004, size, length(from)));
}

void fragment() {
	vec3 n = normalize(way);
	vec3 color = COLOR.rgb;
	float painted = 0.0;
	if (COLOR.a < 0.9) {
		painted = 1.0;
		// The second color fills the side below the chrome spear.
		float line = 0.5 - 0.1 * smoothstep(-0.55, 0.15, at.z) + 0.12 * smoothstep(0.2, 0.55, at.z);
		color = COLOR.a < 0.25 || at.y < line ? trim : paint;
		if (number >= 0.0) {
			vec4 mark = circle(vec2(at.z * -sign(n.x), 0.535 - at.y), 0.092) * vec4(1, 1, 1, step(0.6, abs(n.x)));
			vec4 tail = circle(vec2(at.x - 0.165, 0.585 - at.y), 0.072) * vec4(1, 1, 1, step(0.4, n.z) * step(0.5, at.z));
			color = mix(mix(color, mark.rgb, mark.a), tail.rgb, tail.a);
		}
	}
	vec3 old = worn(at * 1.3 + luck * vec3(3.7, 1.9, 5.3), n);
	float eaten = smoothstep(0.16, 0.34, old.r - old.b) * smoothstep(0.02, 0.35, UV2.x);
	float fine = worn(at * 5.0 + luck, n).g;
	float chalk = painted * step(0.01, UV2.x) * (0.25 + 0.35 * max(n.y, 0.0)) * smoothstep(0.35, 0.95, fine);
	color = mix(color, color * 0.75 + 0.2, chalk);
	color *= 0.86 + 0.2 * old.g;
	ALBEDO = mix(color, old * vec3(0.45, 0.35, 0.3), eaten);
	ROUGHNESS = mix(clamp(UV.x + (1.0 - fine) * 0.15, 0.0, 1.0), 0.95, eaten);
	METALLIC = UV.y * (1.0 - eaten);
	SPECULAR = 0.4;
	EMISSION = COLOR.rgb * UV2.y * power;
}
