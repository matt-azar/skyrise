shader_type spatial;
// The capsule's painted skin: panels, rivets, an ochre band and a long journey.

#include "res://game/props/white_room/capsule_bump.gdshaderinc"

uniform vec3 paint : source_color = vec3(0.86, 0.84, 0.76);
uniform vec3 band : source_color = vec3(0.72, 0.46, 0.14);
uniform vec3 metal : source_color = vec3(0.42, 0.43, 0.42);

uniform vec3 origin = vec3(0.0); // For a part whose origin is elsewhere.

varying vec3 place;

// Distance to the nearest of `count` upright seams, in meters.
float upright(float turn, float count, float shift) {
	float share = fract(turn * count + shift);
	return min(share, 1.0 - share) / count * TAU * 0.9;
}

void vertex() {
	place = VERTEX + origin;
}

void fragment() {
	float turn = atan(place.x, place.z) / TAU;
	float level = min(abs(place.y - 0.56), min(abs(place.y - 1.2), min(abs(place.y - 2.03), abs(place.y - 2.36))));
	float side = place.y > 2.03 ? upright(turn, 6.0, 0.0) : upright(turn, 8.0, 0.5);
	float seam = min(level, side);
	float soft = fwidth(seam) + 0.0006;
	float groove = 1.0 - smoothstep(0.0016, 0.0016 + soft, seam);
	// A row of rivets beside each level seam.
	vec2 rivet = vec2((fract(turn * 72.0) - 0.5) * TAU * 0.9 / 72.0, level - 0.03);
	float near = length(rivet);
	float head = (1.0 - smoothstep(0.006, 0.006 + fwidth(near) + 0.0005, near)) * step(0.05, side);
	float dirt = cloud(place * vec3(5.0, 1.6, 5.0) + 7.0) * 0.6 + cloud(place * vec3(38.0, 7.0, 38.0)) * 0.4;
	float chips = smoothstep(0.67, 0.7, cloud(place * 60.0) * 0.55 + cloud(place * 17.0) * 0.45) * smoothstep(0.09, 0.0, seam);
	float low = smoothstep(1.0, 0.45, place.y);
	vec3 color = mix(paint, band, step(0.585, place.y) * step(place.y, 0.7) + step(2.06, place.y) * step(place.y, 2.12));
	color *= mix(1.0, 0.72, smoothstep(0.42, 0.85, dirt) * (0.35 + 0.65 * low));
	color = mix(color, vec3(0.2, 0.17, 0.13), low * smoothstep(0.35, 0.8, dirt) * 0.35);
	color = mix(color, metal, chips);
	color = mix(color, color * 0.28, groove);
	ALBEDO = color * (1.0 - 0.12 * head);
	ROUGHNESS = mix(0.5 + 0.25 * dirt, 0.35, chips);
	METALLIC = chips * 0.8;
	float shown = 1.0 - smoothstep(0.002, 0.008, fwidth(place.y));
	NORMAL = bump(NORMAL, VERTEX, (head * 0.0025 - groove * 0.002) * shown);
}
