shader_type spatial;
// The floors of the moon base: 0 vinyl tile, 1 metal deck, 2 carpet tile, 3 cork tile, 4 studded rubber,
// 5 steel grating over a pan.
// wear.png says where people walk and where dust comes in.

#include "moon_shell.gdshaderinc"

uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int kind = 0;

const float FOOT = 0.3048;

void fragment() {
	vec3 n = normalize(way);
	int room = room_at(at.xz);
	vec4 rect = rect_of(room, at.x);
	float dot_size = max(length(fwidth(at.xz)) * 0.75, 0.00005);
	vec3 trod = texture(wear, plan_uv(at.xz)).rgb;
	vec4 broad = texture(grain, at.xz * 0.23);
	vec4 fine = texture(grain, at.xz * 1.9);
	float lane = trod.r * (0.65 + 0.7 * broad.g);
	vec2 slope = vec2(0.0);
	vec3 color = vec3(0.4);
	float rough = 0.5;
	float metal = 0.0;
	float dark = 0.0;
	vec2 middle = (rect.xy + rect.zw) * 0.5;
	if (kind == 0 || kind == 3) {
		vec2 cell = floor((at.xz - middle) / FOOT);
		vec2 p = (fract((at.xz - middle) / FOOT) - 0.5) * FOOT;
		float luck = chance(cell);
		bool turned = mod(cell.x + cell.y, 2.0) > 0.5;
		vec2 out_way;
		float d = edge_of(p, vec2(FOOT), 0.001, out_way);
		if (kind == 0) {
			vec3 field = room == GALLEY ? vec3(0.500, 0.470, 0.365) : vec3(0.500, 0.535, 0.480);
			vec3 vein = room == GALLEY ? vec3(0.235, 0.225, 0.125) : vec3(0.250, 0.300, 0.255);
			vec2 to_wall = min(at.xz - rect.xy, rect.zw - at.xz);
			if (min(to_wall.x, to_wall.y) < FOOT * 1.5 - 0.02) { // A border along the walls
				field = room == GALLEY ? vec3(0.180, 0.185, 0.080) : vec3(0.165, 0.225, 0.180);
				vein *= 0.5;
			}
			vec2 q = turned ? p.yx : p;
			vec2 where_cut = vec2(luck, fract(luck * 17.3));
			float streak = texture(grain, q * 1.9 + where_cut).a;
			float fleck = texture(grain, q * 4.1 + where_cut.yx).a;
			color = mix(field, vein, smoothstep(0.55, 0.86, streak) * 0.40 + smoothstep(0.62, 0.80, fleck) * 0.26);
			color *= 0.955 + luck * 0.09;
			rough = 0.30 + lane * 0.22;
		} else {
			vec2 q = (turned ? p.yx : p) + vec2(luck, fract(luck * 23.7));
			color = texture(picture, q * 1.4).rgb * vec3(0.50, 0.50, 0.50) * (0.86 + luck * 0.26);
			color = mix(color, vec3(dot(color, vec3(0.4, 0.5, 0.1))), 0.35);
			rough = 0.42 + lane * 0.25;
		}
		dark = line(d, 0.0012, dot_size) * 0.75;
		slope += out_way * -smoothstep(-0.004, 0.0, d) * 0.35 * clamp(0.006 / dot_size, 0.0, 1.0);
		slope += (fine.r - 0.5) * 0.04 + (broad.r - 0.5) * 0.03 + (luck - 0.5) * vec2(0.012, -0.009); // No tile lies quite level.
		color *= 1.0 - lane * 0.16;
	} else if (kind == 1) {
		vec3 x = share(at.x, rect.x, rect.z, 1.2);
		vec3 z = share(at.z, rect.y, rect.w, 0.9);
		vec2 p = vec2(x.x, z.x);
		vec2 size = vec2(x.y, z.y);
		vec2 out_way;
		float d = edge_of(p, size, 0.012, out_way);
		float tread = smoothstep(-0.050, -0.056, d);
		vec3 bump = texture(relief, at.xz * 1.35).rgb * 2.0 - 1.0;
		float high = clamp(length(bump.xy) * 1.5, 0.0, 1.0);
		slope += bump.xy * vec2(-1.0, 1.0) * 0.75 * tread;
		vec3 painted = (room == WORKS ? vec3(0.115, 0.140, 0.125) : vec3(0.135, 0.165, 0.148)) * (0.94 + 0.12 * chance(vec2(x.z, z.z)));
		float bare = smoothstep(0.35, 0.9, lane * (0.55 + high * 0.6) + fine.b * 0.25 * lane);
		color = mix(painted * (0.80 + 0.4 * broad.g), vec3(0.42, 0.43, 0.42), clamp(bare * 0.75 + tread * high * 0.30, 0.0, 1.0));
		color *= 1.0 - (1.0 - tread) * 0.18; // The flat edge holds the dirt.
		metal = bare * 0.6;
		rough = mix(0.55, 0.38, bare) + (fine.g - 0.5) * 0.2;
		float slot;
		float screw = screws(p, size, 0.028, 0.42, dot_size, slope, slot);
		color = mix(color, vec3(0.45), screw * 0.8);
		dark = max(smoothstep(-0.0035 - dot_size * 0.5, -0.001 + dot_size * 0.5, d) * min(1.0, 0.007 / dot_size), slot * 0.8);
		slope += out_way * -smoothstep(-0.008, -0.002, d) * 0.5 * clamp(0.01 / dot_size, 0.0, 1.0);
	} else if (kind == 2) {
		float wide = (rect.z - rect.x) / round((rect.z - rect.x) / 0.5);
		vec2 cell = floor((at.xz - rect.xy) / wide);
		vec2 p = (fract((at.xz - rect.xy) / wide) - 0.5) * wide;
		bool turned = mod(cell.x + cell.y, 2.0) > 0.5;
		vec2 q = turned ? p.yx : p;
		vec2 out_way;
		float d = edge_of(p, vec2(wide), 0.001, out_way);
		vec3 bump = texture(relief, at.xz * 1.6).rgb * 2.0 - 1.0;
		slope += bump.xy * vec2(-1.0, 1.0) * 0.8;
		float rib = sin(q.x * TAU / 0.0125) * clamp(0.004 / dot_size - 0.3, 0.0, 1.0);
		slope += (turned ? vec2(0.0, 1.0) : vec2(1.0, 0.0)) * rib * 0.30;
		float heather = texture(grain, q * vec2(3.0, 9.0) + cell * 0.37).r;
		color = mix(vec3(0.070, 0.092, 0.078), vec3(0.150, 0.175, 0.140), heather) * (turned ? 1.0 : 0.95) * (0.97 + chance(cell) * 0.06);
		color = mix(color, vec3(0.145, 0.150, 0.132), lane * 0.45);
		rough = 0.96;
		dark = line(d, 0.0013, dot_size) * 0.5;
	} else if (kind == 5) {
		// The bars are 28 mm deep. What shows between them is worked out along the line of sight.
		vec3 look = (INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz;
		vec2 lean = look.xz / max(-look.y, 0.12) * 0.028;
		vec3 x = share(at.x, rect.x, rect.z, 0.034);
		vec3 z = share(at.z, rect.y, rect.w, 0.10);
		float bar = line(abs(x.x) - x.y * 0.5, 0.0022, dot_size);
		float rod = line(abs(z.x) - z.y * 0.5, 0.0030, dot_size);
		float hidden = clamp((abs(lean.x) + 0.0044) / x.y, 0.0, 1.0); // By the sides of the bars
		float to_side = lean.x > 0.0 ? x.y * 0.5 - x.x : x.x + x.y * 0.5;
		float flank = mix(clamp((abs(lean.x) - to_side) / max(dot_size, 0.0005) + 0.5, 0.0, 1.0), hidden, smoothstep(0.005, 0.012, dot_size));
		float deep = clamp(to_side / max(abs(lean.x), 0.0001), 0.0, 1.0);
		vec3 pan = vec3(0.030, 0.032, 0.031) * (0.6 + 0.8 * broad.g);
		pan = mix(pan, vec3(0.105, 0.100, 0.094), clamp(trod.g * (0.3 + broad.g), 0.0, 1.0));
		color = mix(pan, vec3(0.20, 0.21, 0.21) * mix(1.0 - 0.65 * deep, 0.6, smoothstep(0.005, 0.012, dot_size)), flank);
		vec3 steel = vec3(0.36, 0.37, 0.37) * (0.85 + 0.3 * fine.a);
		float on = max(bar, rod);
		color = mix(color, steel, on);
		metal = on * 0.6 + flank * 0.3;
		rough = mix(0.85, 0.42, on);
		NORMAL = to_eye(n + vec3((fine.r - 0.5) * 0.1, 0.0, 0.0), VIEW_MATRIX);
		trod.g *= 0.45;
	} else {
		float wide = (rect.z - rect.x) / round((rect.z - rect.x) / 0.5);
		vec2 p = (fract((at.xz - rect.xy) / wide) - 0.5) * wide;
		vec2 out_way;
		float d = edge_of(p, vec2(wide), 0.001, out_way);
		vec2 stud = (fract(p / 0.0357 + 0.5) - 0.5) * 0.0357;
		float far = max(length(stud), 0.0001);
		float seen = clamp(0.007 / dot_size - 0.35, 0.0, 1.0);
		float rim = smoothstep(0.0095, 0.0110, far) * smoothstep(0.0140, 0.0120, far);
		slope += stud / far * -rim * 0.8 * seen;
		float top = smoothstep(0.0125, 0.0115, far);
		color = room == TUBE ? vec3(0.135, 0.165, 0.145) : vec3(0.050, 0.062, 0.055);
		color *= mix(1.0, mix(0.78, 1.18, top), seen) * (0.9 + 0.2 * broad.g);
		color = mix(color, color * 1.55 + 0.012, lane * 0.5 * mix(0.6, top, seen));
		rough = 0.62 - lane * 0.12;
		dark = line(d, 0.0012, dot_size) * 0.6;
	}
	// Dirt keeps to the seams and beside the lanes, and scuffs lie across them.
	float scuff = smoothstep(0.45, 0.9, fine.b * (0.6 + broad.g * 0.7)) * (0.15 + lane) * (kind == 2 ? 0.0 : 1.0);
	color = mix(color, color * 0.45, scuff * 0.45);
	color *= 1.0 - dark;
	float dust = clamp(trod.g * (0.35 + broad.g * 0.9) - 0.18, 0.0, 1.0);
	color = mix(color, vec3(0.265, 0.255, 0.240), dust * 0.75);
	NORMAL = to_eye(n - vec3(slope.x, 0.0, slope.y) * (1.0 - dust * 0.5), VIEW_MATRIX);
	ALBEDO = color;
	METALLIC = metal * (1.0 - dust);
	ROUGHNESS = clamp(mix(rough + (broad.g - 0.5) * 0.18 + scuff * 0.2, 0.95, dust), 0.05, 1.0);
	SPECULAR = 0.45;
	AO = 1.0 - dark * 0.5;
	AO_LIGHT_AFFECT = 0.4;
}
