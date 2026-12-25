shader_type spatial;
// The organist's mirror. It shows a picture of the nave taken from here, moved about by where the eye is, so
// that no second drawing of the church is needed.
uniform sampler2D nave : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 half_angle = vec2(1.026, 0.577); // Tangents of half the picture's angles.
uniform float pitch = -0.0698;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 facing = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 way = reflect(normalize(at - CAMERA_POSITION_WORLD), facing);
	// The picture looks along +X, the length of the church.
	way = vec3(way.x * cos(pitch) + way.y * sin(pitch), way.y * cos(pitch) - way.x * sin(pitch), way.z);
	vec2 uv = vec2(way.z, -way.y) / max(way.x, 0.05) / half_angle * 0.5 + 0.5;
	vec3 seen = texture(nave, clamp(uv, vec2(0.0), vec2(1.0))).rgb;
	ALBEDO = vec3(0.02);
	EMISSION = seen * vec3(0.86, 0.88, 0.84);
	ROUGHNESS = 0.12;
	SPECULAR = 0.4;
}
