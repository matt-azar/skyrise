shader_type spatial;
// The walls of the moon base: pressed panels of enameled aluminum about 1.2 m wide, over a lower
// row that suits the room. Walls stand between two rooms, so each side looks up its own.

#include "moon_shell.gdshaderinc"

uniform sampler2D walnut : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

const float RAIL = 0.90; // Between the rows
const float TOP = 2.36; // The cove begins here.

const int ENAMEL = 0;
const int VENEER = 1;
const int PADDED = 2;
const int PIERCED = 3;

void fragment() {
	vec3 n = normalize(way);
	bool level = abs(n.y) > 0.7;
	bool on_z = abs(n.x) > abs(n.z); // The wall runs along z.
	int room = room_at(at.xz + n.xz * 0.2);
	vec4 rect = rect_of(room, at.x);
	vec3 along = on_z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 up = level ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	float u = on_z ? at.z : at.x;
	float v = level ? at.z : at.y;
	float dot_size = max(length(fwidth(at)) * 0.75, 0.00005);

	vec3 high = vec3(0.620, 0.645, 0.605);
	vec3 low = vec3(0.275, 0.370, 0.290);
	int high_kind = ENAMEL;
	int low_kind = ENAMEL;
	float used = 1.0;
	switch (room) {
		case GALLEY: high = vec3(0.660, 0.620, 0.520); low = vec3(0.62, 0.52, 0.46); low_kind = VENEER; break;
		case BUNKS: high = vec3(0.630, 0.580, 0.480); low = vec3(0.335, 0.235, 0.125); low_kind = PADDED; break;
		case CONTROL: high = vec3(0.560, 0.610, 0.555); low = vec3(0.080, 0.125, 0.098); high_kind = PIERCED; break;
		case DOME: high = vec3(0.330, 0.375, 0.345); low = vec3(0.070, 0.105, 0.085); break;
		case WORKS: high = vec3(0.580, 0.610, 0.565); low = vec3(0.190, 0.265, 0.210); used = 1.6; break;
		case TUBE: low = vec3(0.430, 0.490, 0.420); used = 1.3; break;
	}

	vec4 fine = texture(grain, vec2(u, v) * 1.7);
	vec4 broad = texture(grain, vec2(u, v) * vec2(0.37, 0.31) + 0.13);
	vec2 slope = vec2(0.0);
	vec3 color = high;
	float rough = 0.36;
	float metal = 0.0;
	float dark = 0.0;
	bool is_low = v < RAIL;
	int kind = is_low ? low_kind : high_kind;
	if (!level && room != OUTSIDE) {
		vec3 part = on_z ? share(at.z, rect.y, rect.w, 1.2) : share(at.x, rect.x, rect.z, 1.2);
		float from = is_low ? 0.11 : RAIL + 0.028;
		float to = is_low ? RAIL : TOP;
		if (v > TOP) {
			from = TOP;
			to = 3.0;
		}
		vec2 p = vec2(part.x, v - (from + to) * 0.5);
		vec2 size = vec2(part.y, to - from);
		float tone = chance(vec2(part.z + (on_z ? 40.0 : 0.0), is_low ? 1.0 : 2.0) + rect.xy) - 0.5;
		if (is_low) {
			color = low;
		}
		float slot = 0.0;
		if (kind == VENEER) {
			// Sheets cut from one log, so the figure runs on. The grain stands upright.
			vec3 wood = texture(walnut, vec2(v * 0.55 + part.z * 0.37, u * 0.62)).rgb;
			color = pow(wood, vec3(1.12)) * low * (1.0 + tone * 0.16);
			rough = 0.40;
			dark = pressed(p, size, 0.2, dot_size, slope);
			vec2 out_way;
			float bead = edge_of(p, size, 0.002, out_way);
			float strip = clamp((0.010 + bead) / dot_size + 0.5, 0.0, 1.0);
			color = mix(color, vec3(0.62, 0.64, 0.65), strip * 0.8);
			metal = strip * 0.6;
		} else if (kind == PADDED) {
			// Vinyl over foam, sewn in channels.
			vec2 out_way;
			float d = edge_of(p, size, 0.04, out_way);
			float channel = part.y / 5.0;
			float c = mod(p.x + part.y * 0.5, channel) - channel * 0.5;
			float puff = sin(c / channel * PI);
			float seen = clamp(0.05 / dot_size, 0.0, 1.0);
			slope.x += puff * abs(puff) * 0.30 * seen;
			slope += out_way * -smoothstep(-0.05, 0.0, d) * 0.9 * seen;
			slope += (fine.rg - 0.5) * 0.10;
			dark = max(line(abs(c) - channel * 0.5, 0.0022, dot_size) * 0.75, smoothstep(-0.006 - dot_size, 0.0, d));
			color *= 1.0 + tone * 0.06 + (1.0 - abs(puff)) * 0.03;
			rough = 0.58;
			used *= 0.6;
		} else {
			dark = pressed(p, size, 0.052, dot_size, slope);
			color *= 1.0 + tone * 0.035;
			if (kind == PIERCED) { // Sound goes into the holes.
				vec2 out_way;
				float inside = step(edge_of(p, size, 0.02, out_way), -0.075);
				vec2 hole = fract(p / 0.026) - 0.5;
				float open = clamp((0.0042 - length(hole) * 0.026) / dot_size + 0.5, 0.0, 1.0);
				float even = 0.082; // How much of the sheet is holes
				color *= 1.0 - 0.85 * inside * mix(open, even, smoothstep(0.004, 0.010, dot_size));
			}
			float screw = screws(p, size, 0.024, 0.24, dot_size, slope, slot);
			color = mix(color, vec3(0.50, 0.52, 0.53), screw * 0.8);
			metal = screw * 0.7;
			dark = max(dark, slot * 0.8);
		}
		// The aluminum rail between the rows
		float rail = (v - RAIL - 0.014) / 0.014;
		if (abs(rail) < 1.0) {
			color = vec3(0.56, 0.58, 0.59) * (0.92 + fine.a * 0.16);
			metal = 0.75;
			rough = 0.34;
			dark = smoothstep(0.86, 1.0, abs(rail)) * 0.6;
			slope = vec2(0.0, -rail * rail * rail * 0.8);
		}
		// Hands, boots and carts
		float knee = smoothstep(0.75, 0.12, v) * used;
		float mark = smoothstep(0.52, 0.95, fine.b * (0.55 + broad.g)) * (0.10 + 0.55 * knee);
		color = mix(color, color * 0.42, mark * 0.6);
		color *= 1.0 - knee * 0.20 * smoothstep(0.35, 0.75, broad.g);
		vec2 unused;
		color *= 1.0 - 0.14 * smoothstep(0.035, 0.0, abs(edge_of(p, size, 0.02, unused))) * broad.g * (1.0 - metal);
		rough += mark * 0.3;
	}
	color *= 1.0 - dark * 0.80;
	slope += (fine.r - 0.5) * vec2(0.05, 0.035) + (broad.r - 0.5) * 0.035;
	NORMAL = to_eye(n - along * slope.x - up * slope.y, VIEW_MATRIX);
	ALBEDO = color;
	METALLIC = metal;
	ROUGHNESS = clamp(rough + (broad.g - 0.5) * 0.22 + dark * 0.4, 0.05, 1.0);
	SPECULAR = 0.5;
	AO = 1.0 - dark * 0.7;
	AO_LIGHT_AFFECT = 0.5;
}
