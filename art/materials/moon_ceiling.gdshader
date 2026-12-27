shader_type spatial;
// The ceilings of the moon base: metal trays in a grid of aluminum bars, with holes against
// the noise in the working rooms. Seams meet the walls' panels.

#include "moon_shell.gdshaderinc"

void fragment() {
	vec3 n = normalize(way);
	int room = room_at(at.xz);
	vec4 rect = rect_of(room, at.x);
	float dot_size = max(length(fwidth(at)) * 0.75, 0.00005);
	vec3 color = vec3(0.63, 0.65, 0.61);
	bool pierced = true;
	switch (room) {
		case GALLEY: color = vec3(0.67, 0.63, 0.53); pierced = false; break;
		case BUNKS: color = vec3(0.60, 0.555, 0.46); pierced = false; break;
		case CONTROL: color = vec3(0.40, 0.44, 0.40); break;
		case DOME: color = vec3(0.16, 0.19, 0.17); pierced = false; break;
		case TUBE: pierced = false; break;
	}
	vec3 x = share(at.x, rect.x, rect.z, 1.2);
	vec3 z = share(at.z, rect.y, rect.w, 0.6);
	vec2 p = vec2(x.x, z.x);
	vec2 size = vec2(x.y, z.y);
	vec4 fine = texture(grain, at.xz * 1.5);
	vec4 broad = texture(grain, at.xz * 0.29);
	vec2 slope = vec2(0.0);
	vec2 out_way;
	float d = edge_of(p, size, 0.004, out_way);
	float bar = clamp((d + 0.013) / dot_size + 0.5, 0.0, 1.0);
	float lip = smoothstep(-0.030, -0.022, d) * (1.0 - bar) * clamp(0.02 / dot_size, 0.0, 1.0);
	float dark = max(line(d + 0.0145, 0.0022, dot_size) * 0.75, 0.0);
	color *= 1.0 + (chance(vec2(x.z, z.z) + rect.xy) - 0.5) * 0.045;
	if (pierced) {
		vec2 hole = fract(p / 0.022) - 0.5;
		float open = clamp((0.0033 - length(hole) * 0.022) / dot_size + 0.5, 0.0, 1.0);
		float inside = step(d, -0.055);
		color *= 1.0 - 0.80 * inside * mix(open, 0.071, smoothstep(0.0035, 0.009, dot_size));
	} else {
		float pillow = clamp((-d - 0.03) / 0.10, 0.0, 1.0); // Pressed a little toward the room
		slope -= out_way * (1.0 - pillow) * pillow * 0.35;
	}
	color = mix(color, room == DOME ? vec3(0.10, 0.11, 0.105) : vec3(0.60, 0.62, 0.62), bar);
	slope += out_way * lip * 0.8 + (fine.r - 0.5) * 0.04;
	color *= (1.0 - dark * 0.85) * (0.96 + 0.08 * broad.g) * (1.0 - lip * 0.12);
	NORMAL = to_eye(n - vec3(slope.x, 0.0, slope.y), VIEW_MATRIX);
	ALBEDO = color;
	METALLIC = bar * 0.55;
	ROUGHNESS = mix(0.62, 0.42, bar) + (broad.g - 0.5) * 0.15;
	SPECULAR = 0.4;
	AO = 1.0 - dark * 0.6;
	AO_LIGHT_AFFECT = 0.4;
}
