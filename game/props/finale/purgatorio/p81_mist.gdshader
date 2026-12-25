shader_type spatial;
// Sheets of morning mist that lie under the terrace, with the sea between them.
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never;

uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
uniform vec3 color : source_color = vec3(0.80, 0.83, 0.88);
uniform vec3 lit : source_color = vec3(1.0, 0.86, 0.68); // On the side of the sun.
uniform float thick = 0.6;
uniform float meters = 70.0;
uniform float sunlit = 0.0;
uniform vec3 sun_way = vec3(1.0, 0.4, 0.0);
uniform float height = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += 1.4 * sin(at.x * 0.07 + TIME * 0.11 + height) * sin(at.z * 0.09 - TIME * 0.07);
}

void fragment() {
	vec2 p = at.xz / meters + height * 0.137;
	vec2 blow = vec2(0.0021, 0.0034) * TIME;
	float bent = texture(clouds, p * 0.7 - blow).r;
	float a = texture(clouds, p + blow + bent * 0.09).g * 0.55 + texture(clouds, p * 2.3 - blow * 1.6 + bent * 0.13).r * 0.45;
	float much = smoothstep(0.40, 0.80, a);
	vec3 to = normalize(at - CAMERA_POSITION_WORLD);
	float toward = pow(max(dot(normalize(to.xz + vec2(1e-12)), normalize(sun_way.xz + vec2(1e-12))), 0.0), 3.0);
	float away = length(at.xz - vec2(6.0, -10.0));
	ALBEDO = mix(color * mix(0.85, 1.06, a), lit * 1.15, clamp(sunlit * (0.35 + 0.65 * toward) + toward * 0.10, 0.0, 1.0));
	ALPHA = much * thick * (1.0 - smoothstep(110.0, 230.0, away)) * smoothstep(1.0, 9.0, distance(at, CAMERA_POSITION_WORLD)) * smoothstep(0.02, 0.20, abs(to.y));
}
