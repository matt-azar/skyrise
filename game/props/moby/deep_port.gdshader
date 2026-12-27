shader_type spatial;
// The inside of the helmet around the player's sight: old brass and tinned copper. It works its light
// out by itself, from which way the metal faces, so it looks like metal in the sea and in a lit room.
// UV.y is 0 to 1 on the tube and rim, 1 to 2 on the flange, and 2 to 3 on the shell.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float wet = 0.0;

varying vec3 spot;

void vertex() {
	spot = VERTEX;
}

void fragment() {
	vec3 to_middle = normalize(vec3(-spot.xy, 0.02));
	vec3 n = normalize(NORMAL);
	if (dot(n, vec3(to_middle.xy * 0.6, 1.0)) < 0.0) { // The side that can be seen
		n = -n;
	}
	vec2 at = spot.xy * 9.0;
	float broad = texture(grain, at * 0.35).r;
	float fine = texture(grain, at * 2.6).r;
	float drawn = texture(grain, vec2(UV.x * 0.25, UV.y * 3.0)).r; // Lines left by the lathe
	float shell = smoothstep(1.97, 2.05, UV.y);
	float flange = smoothstep(0.97, 1.02, UV.y) * (1.0 - shell);
	n = normalize(n + vec3(broad - 0.5, fine - 0.5, 0.0) * mix(0.35, 1.0, shell));
	vec3 brass = vec3(0.60, 0.40, 0.15);
	vec3 copper = mix(vec3(0.46, 0.24, 0.13), vec3(0.42, 0.40, 0.36), smoothstep(0.42, 0.62, broad)); // The tin has worn off here and there
	vec3 metal = mix(brass, copper, shell);
	float tarnish = smoothstep(0.35, 0.75, broad * 0.6 + fine * 0.4 + 0.22 * flange);
	metal *= mix(1.0, 0.38, tarnish);
	metal = mix(metal, vec3(0.13, 0.22, 0.17), 0.35 * smoothstep(0.66, 0.84, fine * 0.5 + broad * 0.55) * (1.0 - 0.6 * shell)); // Verdigris
	// What the metal mirrors: the view's light from the front, brighter above, and the dark head inside.
	vec3 front = mix(vec3(0.40, 0.33, 0.26), vec3(0.050, 0.080, 0.095), wet);
	vec3 above = mix(vec3(0.78, 0.66, 0.50), vec3(0.135, 0.20, 0.215), wet);
	float inward = clamp(dot(n, to_middle), 0.0, 1.0); // The tube's wall is lit through the glass
	vec3 light = front * (0.16 + 0.95 * inward) + above * 0.42 * pow(clamp(n.y * 0.75 + n.z * 0.35, 0.0, 1.0), 2.0);
	vec3 r = reflect(vec3(0.0, 0.0, -1.0), n);
	light += above * 1.7 * pow(clamp(dot(r, normalize(vec3(-0.35, 0.75, 0.55))), 0.0, 1.0), 14.0);
	light += front * 1.2 * pow(clamp(dot(r, normalize(vec3(0.6, -0.5, 0.6))), 0.0, 1.0), 10.0);
	light *= 0.8 + 0.4 * drawn;
	// Grime where parts meet, and the shell goes off into the dark behind the ears
	float corner = min(smoothstep(0.0, 0.10, abs(UV.y - 1.0)), smoothstep(0.0, 0.10, abs(UV.y - 2.0)));
	light *= mix(0.35, 1.0, corner) * mix(1.0, 0.5, smoothstep(2.0, 2.5, UV.y));
	ALBEDO = metal * light + metal * mix(vec3(0.02), vec3(0.003, 0.007, 0.008), wet);
}
