// The sky of level 94, for its dome and for whatever mirrors it. D94Heaven sets these.

uniform mat3 sky = mat3(1.0); // From the stars' own directions (ecliptic) to the world's.
uniform sampler2D milky_way : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D figures : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 deep : source_color = vec3(0.045, 0.075, 0.24);
uniform vec3 high : source_color = vec3(0.025, 0.036, 0.15);
uniform vec3 leaf : source_color = vec3(1.0, 0.74, 0.34);

const vec3 BELOW = vec3(0.0, -0.4695, -0.8829); // The way to the seven spheres.

vec2 heaven_uv(vec3 way) {
	return vec2(fract(atan(way.y, way.x) / TAU), acos(clamp(way.z, -1.0, 1.0)) / PI);
}

// The air of the eighth sphere without stars: lapis, lighter toward the spheres below.
vec3 heaven_air(vec3 way) {
	float low = smoothstep(0.75, -0.55, way.y);
	float near = pow(max(dot(way, BELOW) * 0.5 + 0.5, 0.0), 7.0);
	return mix(high, deep, low) * 0.46 + vec3(0.030, 0.050, 0.135) * near;
}

// What a polished thing sees in a direction. `blur` is a level of the pictures.
vec3 heaven_mirror(vec3 way, float blur) {
	vec3 own = way * sky;
	vec2 at = heaven_uv(own);
	vec3 milk = textureLod(milky_way, at, blur).rgb;
	vec3 drawn = textureLod(figures, at, blur + 1.0).rgb;
	return heaven_air(way) * 1.3 + milk * milk * 1.6 + leaf * (drawn.r * 0.7 + drawn.g * 0.12);
}
