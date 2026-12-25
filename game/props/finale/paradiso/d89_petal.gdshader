shader_type spatial;
// A petal of rose alabaster, thin enough for light to come through, with gilded edges.
// UV is across and up, UV2 the meters from the edge and along it. The points' colors: red how
// open, green how clear of the petals in front, blue the rolled lip.
render_mode ambient_light_disabled, cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/props/finale/paradiso/d89_air.gdshaderinc"

uniform float ornament = 1.0; // The size of what is engraved.
uniform float lap = 0.73; // Where the next petal's edge lies over this one.
uniform float bloom = 0.0; // The whole rose opens by this.
uniform float swing = 2.4; // How far its tip then goes out, in meters.
uniform vec4 own[12]; // Each petal takes the color of one note, in their order, and by how much.
uniform float inner = 1.0; // Light from inside the stone.
uniform float wide = 8.0; // Half its width, in meters.
uniform float tall = 7.0;
uniform vec3 deep : source_color = vec3(0.36, 0.025, 0.10);
uniform vec3 rose : source_color = vec3(0.80, 0.17, 0.20);
uniform vec3 blush : source_color = vec3(0.94, 0.50, 0.43);
uniform vec3 pale : source_color = vec3(1.0, 0.80, 0.66);
uniform vec3 leaf : source_color = vec3(1.0, 0.70, 0.30);

varying vec3 at;
varying vec3 facing;
varying float chance;
varying vec4 mine;

float line(float x, float half_wide) {
	float soft = max(fwidth(x), 0.0005);
	return smoothstep(half_wide + soft, half_wide - soft * 0.5, abs(x)) * clamp(half_wide * 2.0 / soft, 0.0, 1.0);
}

void vertex() {
	float h = clamp(COLOR.a, 0.0, 1.0);
	chance = INSTANCE_CUSTOM.x;
	mine = own[int(INSTANCE_CUSTOM.y * 12.0 + 0.5) % 12];
	VERTEX.z -= bloom * swing * h * h;
	VERTEX.y -= bloom * swing * 0.25 * h * h;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	// Where two sides of the rim meet, their normals can cancel each other, and colors run past 0 and 1.
	vec3 n = length(facing) > 0.001 ? normalize(FRONT_FACING ? facing : -facing) : vec3(0.0, 1.0, 0.0);
	vec3 seen = clamp(COLOR.rgb, 0.0, 1.0);
	float u = UV.x;
	float v = UV.y;
	float d = UV2.x;
	float lip = seen.b;
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	float cloud;
	float fine;
	bool low = finale_detail < 0.25;
	if (low) { // The grain laid along the petal takes two looks at the picture instead of six.
		vec2 sheet = vec2(u * wide, v * tall);
		cloud = dot(texture(stone_grain, sheet / 6.0 + chance * 3.0).rgb, vec3(0.333));
		fine = dot(texture(stone_grain, sheet.yx / 1.3).rgb, vec3(0.333));
	} else {
		cloud = dot(grain3(at / 6.0 + chance * 3.0, w), vec3(0.333));
		fine = dot(grain3(at / 1.3, w), vec3(0.333));
	}

	// Alabaster: wine at the root, rose, blush, and almost white where it is thinnest.
	float up = v + (cloud - 0.5) * 0.35 + (chance - 0.5) * 0.08;
	vec3 stone = mix(deep, rose, smoothstep(0.02, 0.42, up));
	stone = mix(stone, blush, smoothstep(0.30, 0.80, up));
	float thin = exp(-max(d, 0.0) / (0.05 * wide + 0.35)) * smoothstep(0.05, 0.5, v);
	stone = mix(stone, pale, thin * 0.75);
	stone *= mix(0.86, 1.12, fine);

	// Veins fan out from the root, and fork.
	float fan = atan(u * wide, (v + 0.12) * tall) + (soft_noise(vec2(u * 5.0, v * 6.0) + chance * 9.0) - 0.5) * 0.05;
	float reach = length(vec2(u * wide, (v + 0.12) * tall));
	float one = (fract(fan * 11.0 + 0.5) - 0.5) / 11.0 * reach;
	float mid = exp(-pow(abs(u * wide / (0.16 * ornament)), 2.0)) * smoothstep(0.96, 0.7, v); // The rib in the middle.
	float two = (fract(fan * 22.0 + 0.5) - 0.5) / 22.0 * reach;
	float four = (fract(fan * 66.0) - 0.5) / 66.0 * reach;
	float clear = smoothstep(0.75, 1.1, d / ornament);
	float vein = max(line(one, 0.022 * ornament), line(two, 0.013 * ornament) * smoothstep(0.30, 0.42, v)) * clear;
	vein = max(vein, line(u * wide, 0.05 * ornament * (1.1 - v)) * clear);
	float hair = line(four, 0.006 * ornament) * clear * 0.45;

	// The border: a line, beads, a line, and small flames that point inward.
	float along = UV2.y / ornament;
	float e = d / ornament;
	float border = max(line(e - 0.29, 0.012), line(e - 0.62, 0.022));
	vec2 bead = vec2((fract(along / 0.21) - 0.5) * 0.21, e - 0.45);
	float soft = max(fwidth(e), 0.001) * 1.2;
	float pearl = smoothstep(0.060 + soft, 0.060 - soft, length(bead));
	float beside = (fract(along / 0.42) - 0.5) * 0.42;
	float flame = e - 0.62;
	float tongue = smoothstep(soft, -soft, abs(beside + 0.02 * sin(flame * 22.0)) - 0.045 * (1.0 - flame / 0.36)) * step(0.0, flame) * step(flame, 0.36);
	float far_blur = clamp(1.6 - soft * 12.0, 0.0, 1.0);
	float gilt = max(max(border, max(pearl, tongue) * far_blur), lip) * step(0.02, v);
	gilt = max(gilt, smoothstep(0.15 + soft, 0.15 - soft, e) * step(0.02, v)); // The edge itself.
	float band = smoothstep(0.62 + soft, 0.62 - soft, e) * (1.0 - gilt);
	stone = mix(stone, mix(deep, rose, 0.35), band * 0.8); // Wine behind the gold, so that it can be read from afar.
	thin *= 1.0 - band * 0.8;
	gilt = max(gilt, vein * 0.55 * smoothstep(0.1, 0.5, v));

	// Engraving catches light on one side.
	n = normalize(n + vec3(1.0, 0.0, 0.0) * sign(one) * vein * 0.15 + (fine - 0.5) * 0.12 + normalize(vec3(bead.x, bead.y, 0.02)) * pearl * 0.25);

	float cover = mix(0.42, 1.0, smoothstep(lap + 0.05, lap - 0.22, u)); // Behind its neighbor's edge.
	float open = seen.r * mix(cover, 1.0, lip * 0.6);
	vec3 light = finale_light(at, n, sqrt(max(open, 0.0)), vec2(open, seen.g * cover), 0.35);
	light *= mix(vec3(0.22, 0.13, 0.52), vec3(1.0), smoothstep(0.25, 1.0, open)); // Lapis and wine in the shade.
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 3.0);
	vec3 mirrored = low && gilt < 0.05 && edge < 0.1 ? vec3(0.4, 0.2, 0.18) : surroundings(reflect(-view, n));

	vec3 through = stone * stone * inner * (0.04 + 0.80 * thin + 0.30 * smoothstep(0.45, 1.0, v)) * (1.0 - vein * 0.6 - hair * 0.5) * mix(0.55, 1.0, cover);
	light *= 0.72 + 0.5 * v; // More comes from the open sky than from below.
	vec3 body = stone * light * (1.0 - vein * 0.35 - hair * 0.4) * (1.0 - mid * 0.18) + through + mirrored * edge * 0.12 * open;
	vec3 metal = leaf * mix(0.85, 1.1, fine) * (mirrored * 0.55 + light * 0.5) * mix(0.45, 1.0, open) + leaf * inner * (0.35 * lip + 0.12);

	float far = length(at.xz) + max(at.y - 4.0, 0.0) * 0.8;
	vec3 note = waves_at(far);
	vec3 color = mix(body, metal, gilt);
	color += mine.rgb * mine.a * inner * (0.42 * thin + 0.10 * vein + 0.035 + 0.10 * band) * mix(0.3, 1.0, open);
	color += note * (stone * (0.22 + 0.9 * thin) + vein * 0.5 + gilt * 0.8) * mix(0.35, 1.0, open);
	ALBEDO = mix(stone * 0.5, leaf * 0.3, gilt);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = mix(0.45, 0.3, gilt);
	METALLIC = gilt * 0.7;
	SPECULAR = 0.35;
	EMISSION = color;
}
