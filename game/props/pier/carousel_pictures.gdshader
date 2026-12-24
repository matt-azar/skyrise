shader_type spatial;
// The painted scenes and the old mirrors. Where the picture's alpha is low it is mirror, and
// shows a made-up room: a dim floor, a dark ceiling and strings of bulbs that slide past.
uniform sampler2D pictures : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec4 picture = texture(pictures, UV);
	vec3 worn = texture(wear, vec2(at.x + at.z, at.y) * 1.1).rgb;
	float glass = 1.0 - smoothstep(0.35, 0.8, picture.a);
	float gone = smoothstep(0.76, 0.785, worn.r) * (1.0 - glass);
	vec3 color = mix(picture.rgb, vec3(0.24, 0.17, 0.11), gone);
	color *= 1.0 - 0.45 * worn.g;
	color *= mix(1.0, 0.65, worn.b * worn.b);

	vec3 way = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, normalize(NORMAL + (worn.brg - 0.5) * 0.02)), 0.0)).xyz;
	vec3 room = mix(vec3(0.10, 0.075, 0.05), vec3(0.045, 0.06, 0.075), smoothstep(-0.35, 0.15, way.y));
	room += vec3(0.34, 0.20, 0.09) * exp(-pow((way.y - 0.18) * 5.0, 2.0));
	float round_ = atan(way.x, way.z) * 9.0;
	float string_ = way.y - 0.24 - 0.05 * cos(round_);
	vec2 bulb = vec2(fract(round_ * 1.6) - 0.5, string_ * 9.0);
	room += vec3(1.0, 0.62, 0.28) * smoothstep(0.17, 0.05, length(bulb)) * 2.2;
	ALBEDO = mix(color, vec3(0.02), glass);
	EMISSION = room * glass * (0.65 + 0.35 * worn.b) * mix(0.25, 1.0, smoothstep(0.05, 0.3, picture.g));
	ROUGHNESS = mix(0.55 + 0.3 * gone, 0.1, glass);
	SPECULAR = mix(0.5, 0.15, glass);
}
