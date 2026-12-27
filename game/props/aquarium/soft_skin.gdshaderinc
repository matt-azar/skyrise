// An octopus's skin: red-brown, or pale, or whatever the wall behind it is.

uniform vec3 skin_dark : source_color = vec3(0.32, 0.075, 0.045);
uniform vec3 skin_light : source_color = vec3(0.72, 0.27, 0.15);
uniform vec3 camo_color : source_color = vec3(0.4, 0.5, 0.5);
uniform float camo = 0.0;
uniform float pale = 0.0;
uniform float flush = 0.0;
uniform float bumps = 0.0; // Raises the skin into points, as hiding does.
uniform float cloud_at = 0.0; // Dark bands that pass over the skin.

float grain(vec3 p) {
	return fract(sin(dot(floor(p), vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

float cloud(vec3 p) {
	vec3 i = floor(p);
	vec3 f = smoothstep(0.0, 1.0, fract(p));
	vec2 e = vec2(0.0, 1.0);
	return mix(
		mix(mix(grain(i), grain(floor(i + e.yxx + 0.5)), f.x), mix(grain(floor(i + e.xyx + 0.5)), grain(floor(i + e.yyx + 0.5)), f.x), f.y),
		mix(mix(grain(floor(i + e.xxy + 0.5)), grain(floor(i + e.yxy + 0.5)), f.x), mix(grain(floor(i + e.xyy + 0.5)), grain(floor(i + e.yyy + 0.5)), f.x), f.y), f.z);
}

// `p` moves with the skin. `inner` is 1 on the pale side of the arms.
vec3 skin(vec3 p, vec3 world, float inner) {
	float wide = cloud(p * 11.0);
	float fine = cloud(p * 34.0 + 5.0);
	float tiny = cloud(p * 95.0);
	float net = 1.0 - smoothstep(0.0, 0.16, abs(cloud(p * 21.0 + 9.0) - 0.5));
	vec3 color = mix(skin_dark, skin_light, clamp(wide * 0.65 + fine * 0.45 - 0.05, 0.0, 1.0));
	color = mix(color, skin_dark * 0.6, net * 0.55);
	color += skin_light * smoothstep(0.72, 0.9, tiny) * 0.45;
	color = mix(color, color * vec3(1.25, 0.62, 0.5), flush);
	color *= 1.0 - 0.5 * flush * smoothstep(0.35, 0.9, sin(p.y * 9.0 + p.x * 7.0 - cloud_at * 3.0));
	vec3 white = mix(vec3(0.82, 0.78, 0.72), vec3(0.5, 0.36, 0.32), net * 0.5 + tiny * 0.15);
	color = mix(color, white, pale);
	// The same speckle as the tank's wall, in the same places.
	float wall = mix(1.0, cloud(world * 5.0) * 0.8 + cloud(world * 21.0) * 0.7 + 0.25, 0.45);
	color = mix(color, camo_color * wall * (0.86 + 0.22 * fine), camo);
	vec3 cream = mix(vec3(0.85, 0.6, 0.5), color, 0.3);
	return mix(color, cream, inner * (1.0 - camo * 0.7));
}
