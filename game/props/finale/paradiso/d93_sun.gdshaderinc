// How the lamp falls on Saturn's materials. `gilt` is set in fragment().
void light() {
	float facing_it = dot(NORMAL, LIGHT);
	float lit = clamp((facing_it + 0.08) / 1.08, 0.0, 1.0);
	lit *= smoothstep(-0.08, 0.16, facing_it); // Along a wall a shadow breaks up into dots.
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI * mix(1.0, 0.75, gilt);
	float h = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	float glint = mix(pow(abs(h), 40.0) * 0.05, pow(abs(h), 26.0) * 0.8 + pow(abs(h), 160.0) * 1.6, gilt);
	SPECULAR_LIGHT += glint * lit * ATTENUATION * LIGHT_COLOR / PI * mix(vec3(1.0), D93_GOLD * 1.15, gilt);
}
