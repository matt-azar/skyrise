shader_type spatial;
render_mode unshaded;
// Everything in the craft's room that isn't its skin: seats, shelves, stalks, buds. The
// room has its own light, the same whatever the hangar or the sky outside is doing.
// `warm` is how much a thing minds being touched.

uniform float shade = 1.0;
uniform float dim = 1.0; // Out over the city the room keeps its lights down.
uniform float clear = 0.0; // What grows on the wall goes with the wall.
instance uniform float warm = 0.0;

varying vec3 up_and_out;
varying vec3 world;

void vertex() {
	up_and_out = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	world = VERTEX;
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1) * 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void fragment() {
	if (clear > 0.0 && hash(floor(world * 60.0)) < clear * 1.02) {
		discard;
	}
	vec3 n = normalize(up_and_out) * (FRONT_FACING ? 1.0 : -1.0);
	float rim = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	// Light from the crown, a glow from where the wall meets the floor, and its own.
	float high = 0.5 + 0.5 * n.y;
	float level = 1.0 - abs(n.y);
	vec3 skin = mix(vec3(0.60, 0.56, 0.62), vec3(0.74, 0.66, 0.84), rim * rim) * shade;
	vec3 light = vec3(0.70, 0.66, 0.78) * pow(high, 1.8) + vec3(0.40, 0.32, 0.56) * level * 0.55 + vec3(0.13, 0.10, 0.20);
	float gleam = pow(clamp(dot(normalize(NORMAL), normalize(VIEW + (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)), 0.0, 1.0), 40.0);
	vec3 glow = vec3(0.62, 0.50, 1.0) * (pow(rim, 3.0) * 0.18 + warm * (0.30 + 0.9 * pow(rim, 1.5)));
	ALBEDO = (skin * light + vec3(0.30) * gleam * shade) * dim + glow * mix(0.6, 1.0, dim);
}
