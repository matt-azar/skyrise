shader_type spatial;
// What rounds the corner between the walls and the ceiling, with a strap over every seam of the panels.

#include "moon_shell.gdshaderinc"

void fragment() {
	vec3 n = normalize(way);
	int room = room_at(at.xz);
	vec4 rect = rect_of(room, at.x);
	bool on_z = abs(n.x) > abs(n.z);
	float dot_size = max(length(fwidth(at)) * 0.75, 0.00005);
	vec3 along = on_z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 part = on_z ? share(at.z, rect.y, rect.w, 1.2) : share(at.x, rect.x, rect.z, 1.2);
	vec3 color = vec3(0.620, 0.645, 0.605);
	switch (room) {
		case GALLEY: color = vec3(0.660, 0.620, 0.520); break;
		case BUNKS: color = vec3(0.630, 0.580, 0.480); break;
		case CONTROL: color = vec3(0.480, 0.525, 0.480); break;
		case DOME: color = vec3(0.230, 0.265, 0.240); break;
	}
	float off = abs(part.x) - part.y * 0.5; // To the seam, less than none
	float side = part.x < 0.0 ? 1.0 : -1.0;
	vec4 fine = texture(grain, (on_z ? at.zy : at.xy) * 1.6);
	vec4 broad = texture(grain, (on_z ? at.zy : at.xy) * 0.33);
	float strap = clamp((off + 0.028) / dot_size + 0.5, 0.0, 1.0);
	float step_down = smoothstep(-0.034, -0.029, off) * (1.0 - smoothstep(-0.028, -0.022, off)) * clamp(0.012 / dot_size, 0.0, 1.0);
	float dark = line(off + 0.0295, 0.0018, dot_size);
	color = mix(color * (0.98 + 0.04 * chance(vec2(part.z, on_z ? 3.0 : 5.0))), color * 0.93, strap);
	color *= (1.0 - dark * 0.55) * (0.95 + broad.g * 0.09);
	NORMAL = to_eye(n + along * side * step_down * 0.6 + (fine.r - 0.5) * 0.05 * along, VIEW_MATRIX);
	ALBEDO = color;
	ROUGHNESS = 0.42 + (broad.g - 0.5) * 0.2;
	SPECULAR = 0.5;
}
