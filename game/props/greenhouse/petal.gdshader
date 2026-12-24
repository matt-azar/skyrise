shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Flowers that can open. GreenhouseFlesh.petals stores where each point is on
// its petal, and the bend is worked out here, so opening costs nothing.

instance uniform float open : hint_range(0.0, 1.0) = 0.0;
instance uniform float lit = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);

varying float inner;

void vertex() {
	float along = CUSTOM0.x;
	float across = CUSTOM0.y;
	float part = smoothstep(0.0, 1.0, clamp(open * (1.0 + CUSTOM0.w) - CUSTOM0.w, 0.0, 1.0));
	float lean = mix(CUSTOM1.x, CUSTOM1.z, part);
	float bend = mix(CUSTOM1.y, CUSTOM1.w, part) / CUSTOM2.z;
	bend = abs(bend) < 0.01 ? 0.01 : bend;
	float turned = lean + bend * along;
	float radius = CUSTOM2.x + (cos(lean) - cos(turned)) / bend;
	float height = CUSTOM2.y + (sin(turned) - sin(lean)) / bend;
	vec3 out_way = vec3(sin(CUSTOM0.z), 0.0, cos(CUSTOM0.z));
	vec3 side = vec3(out_way.z, 0.0, -out_way.x);
	vec3 face = vec3(0.0, sin(turned), 0.0) - out_way * cos(turned);
	// A shut petal wraps round the bud. An open one is almost flat.
	float curve = mix(max(radius, 0.012), CUSTOM2.w, part);
	float angle = across / curve;
	VERTEX = out_way * radius + vec3(0.0, height, 0.0) + side * curve * sin(angle) + face * curve * (1.0 - cos(angle));
	NORMAL = face * cos(angle) - side * sin(angle);
	inner = along / CUSTOM2.z;
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2)) * tint.rgb;
	ROUGHNESS = 0.62;
	SPECULAR = 0.3;
	BACKLIGHT = ALBEDO * 0.5;
	EMISSION = ALBEDO * lit * (0.55 + 0.45 * inner);
}
