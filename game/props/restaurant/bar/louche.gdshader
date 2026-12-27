shader_type spatial;
// Absinthe. Clear and green until cold water reaches it, then it clouds from the bottom
// up: slow curls of opal, or an uneven murk if it was hurried.

uniform float low = 0.0; // Heights in the glass, in meters.
uniform float high = 0.1;
uniform float level = 0.05; // Where the drink ends.
uniform float cloud : hint_range(0, 1) = 0.0;
uniform float haste : hint_range(0, 1) = 0.0;
uniform float thin : hint_range(0, 1) = 0.0; // How much water has paled the green.

uniform float strength : hint_range(0, 1) = 1.0; // None is plain water.
instance uniform vec2 disc = vec2(1.0, 0.0); // The round top: how wide it is drawn, and how high it lies.

varying vec3 at;

float grain(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float smoke(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(grain(i), grain(floor(i + vec3(1, 0, 0) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 0) + 0.5)), grain(floor(i + vec3(1, 1, 0) + 0.5)), f.x), f.y);
	float b = mix(mix(grain(floor(i + vec3(0, 0, 1) + 0.5)), grain(floor(i + vec3(1, 0, 1) + 0.5)), f.x), mix(grain(floor(i + vec3(0, 1, 1) + 0.5)), grain(floor(i + vec3(1, 1, 1) + 0.5)), f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
	at = VERTEX * vec3(disc.x, 1.0, disc.x) + vec3(0.0, disc.y, 0.0);
}

void fragment() {
	if (at.y > level + 0.0004) {
		discard;
	}
	float up = clamp((at.y - low) / max(level - low, 0.001), 0.0, 1.0);
	vec3 p = at * vec3(130.0, 70.0, 130.0);
	float curl = smoke(p + vec3(0.0, -TIME * 0.35, TIME * 0.1)) * 0.6 + smoke(p * 2.3 + vec3(TIME * 0.12, -TIME * 0.6, 0.0)) * 0.4;
	// The edge of the cloud climbs, and sends threads ahead of itself.
	float edge = cloud * 1.5 - 0.2 + (curl - 0.5) * (0.35 + haste * 0.5);
	float opal = smoothstep(edge + 0.1, edge - 0.14, up) * smoothstep(0.0, 0.08, cloud);
	opal = mix(opal, opal * (0.55 + 0.45 * smoothstep(0.35, 0.65, curl)), haste);
	vec3 green = mix(vec3(0.36, 0.56, 0.06), vec3(0.5, 0.64, 0.2), thin);
	vec3 milk = mix(mix(vec3(0.62, 0.78, 0.42), vec3(0.8, 0.88, 0.66), thin), vec3(0.6, 0.62, 0.42), haste * 0.7);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(green, milk, opal) + vec3(0.02, 0.05, 0.12) * rim * opal * (1.0 - haste); // An opal is blue at its edges.
	EMISSION = ALBEDO * mix(0.1, 0.22, opal);
	ROUGHNESS = 0.08;
	ALPHA = mix(0.62, 0.97, opal);
	ALBEDO = mix(vec3(0.8, 0.9, 0.92), ALBEDO, strength);
	ALPHA = mix(0.16, ALPHA, strength);
}
