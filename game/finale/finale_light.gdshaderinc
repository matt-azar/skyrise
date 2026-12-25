// The painted light of the finale's levels. FinaleGround sets it for the level that is loaded.
// Two key lights, whose shadows are kept in the points' colors, and light from all around.
// xyz is where a light is, or the way to it when w is negative. w is how far it reaches.

global uniform vec4 finale_key_a;
global uniform vec4 finale_key_b;
global uniform vec4 finale_key_a_color; // Not a source_color: light can be brighter than 1.
global uniform vec4 finale_key_b_color;
global uniform vec4 finale_sky; // From above.
global uniform vec4 finale_ground; // From below.

vec3 finale_key(vec4 key, vec3 color, vec3 at, vec3 normal, float wrap) {
	vec3 way = key.w < 0.0 ? key.xyz : key.xyz - at;
	float far = length(way);
	float falls = key.w < 0.0 ? 1.0 : pow(clamp(1.0 - pow(abs(far / max(key.w, 0.01)), 2.0), 0.0, 1.0), 2.0);
	float lit = clamp((dot(normal, way / max(far, 0.001)) + wrap) / (1.0 + wrap), 0.0, 1.0);
	return color * falls * lit;
}

// `open` is how much of the surroundings a place can see, and `seen` how much of each light.
vec3 finale_light(vec3 at, vec3 normal, float open, vec2 seen, float wrap) {
	vec3 around = mix(finale_ground.rgb, finale_sky.rgb, normal.y * 0.5 + 0.5) * open * open;
	return around + finale_key(finale_key_a, finale_key_a_color.rgb, at, normal, wrap) * seen.x
			+ finale_key(finale_key_b, finale_key_b_color.rgb, at, normal, wrap) * seen.y;
}
