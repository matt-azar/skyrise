shader_type spatial;
// Flames on a sheet, after game/props/hotel/bar_fire.gdshader.
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never;

float random(vec2 at) {
	return fract(sin(dot(at, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = fract(at);
	part = part * part * (3.0 - 2.0 * part);
	return mix(mix(random(cell), random(floor(cell + vec2(1, 0) + 0.5)), part.x), mix(random(floor(cell + vec2(0, 1) + 0.5)), random(floor(cell + vec2(1, 1) + 0.5)), part.x), part.y);
}

void fragment() {
	float own = NODE_POSITION_WORLD.z * 37.0 + NODE_POSITION_WORLD.x * 13.0;
	vec2 at = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float climb = TIME * 1.5;
	float rough = noise(vec2(at.x * 4.0 + own, at.y * 3.0 - climb)) * 0.6 + noise(vec2(at.x * 9.0 - own, at.y * 6.0 - climb * 1.9)) * 0.4;
	at.x += (rough - 0.5) * 0.5 * at.y;
	float tongues = 0.62 + 0.38 * noise(vec2(at.x * 3.4 + own, TIME * 0.9));
	float body = (1.0 - abs(at.x) * 1.15) * tongues - at.y * 0.95 + (rough - 0.5) * 0.75;
	float flame = smoothstep(0.02, 0.42, body) * smoothstep(0.0, 0.08, at.y + 0.03);
	vec3 low = vec3(0.9, 0.16, 0.02);
	vec3 middle = vec3(1.0, 0.62, 0.16);
	vec3 high = vec3(1.0, 0.9, 0.6);
	vec3 color = mix(low, middle, smoothstep(0.1, 0.55, body));
	color = mix(color, high, smoothstep(0.5, 0.95, body));
	ALBEDO = color * flame * 1.1;
}
