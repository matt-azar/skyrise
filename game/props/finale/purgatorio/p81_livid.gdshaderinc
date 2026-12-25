// The livid stone of 81: blue gray and violet, like a bruise, in beds and folds. `sunlit` is 0 on the gray
// morning and 1 when the sun has come through.

uniform float sunlit : hint_range(0.0, 1.0) = 0.0;
uniform vec3 slate : source_color = vec3(0.325, 0.355, 0.40);
uniform vec3 plum : source_color = vec3(0.355, 0.32, 0.375);
uniform vec3 bile : source_color = vec3(0.42, 0.42, 0.36); // The yellow edge of a bruise, and lichen.
uniform vec3 honey : source_color = vec3(0.84, 0.78, 0.70);
uniform vec3 rose : source_color = vec3(0.74, 0.65, 0.64);

// The brightness of a dot of the rock's texture, from 0 to 1.
float level(vec3 dot_) {
	return clamp((dot(dot_, vec3(0.333)) - 0.03) * 12.5, 0.0, 1.0);
}

// `gray` is the brightness of the texture, `wide` a slow noise from 0 to 1, `kind` one number for each bed.
// `toward` is how far it faces the sun: what does not stays a little cold.
vec3 livid(vec3 place, float gray, float wide, float kind, float toward) {
	float folded = 0.5 + 0.5 * sin(place.y * 0.9 + place.z * 0.21 + place.x * 0.3 + wide * 7.0);
	float violet = clamp(smoothstep(0.25, 0.8, folded * 0.55 + kind * 0.5), 0.0, 1.0);
	vec3 cold = mix(slate, plum, violet);
	cold = mix(cold, bile, smoothstep(0.60, 0.78, wide) * 0.45);
	vec3 warm = mix(honey, rose, violet * 0.8);
	vec3 color = mix(cold, warm, sunlit * mix(0.30, 0.74, toward));
	return color * mix(0.5, 1.6, gray);
}
