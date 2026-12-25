shader_type spatial;
// The night past the edges of the floor. The walls and the sky are drawn by where
// the eye looks through them, so the land beyond moves as real land would: the road
// with its lamps to the east and west, trees behind it, open ground, and a town's
// light on low clouds. It fades in the same fog as everything on the floor.
render_mode unshaded, fog_disabled, shadows_disabled;

uniform vec3 fog : source_color = vec3(0.078, 0.095, 0.118);
uniform float lost = 0.0; // 1 while the player is out in the fog.
uniform float ground = 0.0; // How high the floor stands.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable; // Red is soft clouds.

const float THICK = 0.021; // The fog's, as in night.gd.
const float ROAD_FROM = 9.8;
const float ROAD_TO = 14.1;
const float FIRST = 43.0; // The road's lamps, by their distance east and west.
const float APART = 46.0;
const vec3 SODIUM = vec3(1.0, 0.46, 0.12);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float cloud(vec2 at) {
	return textureLod(grain, at, 0.0).r;
}

/// The tops of a row of trees at a distance `far` to the north or south.
float trees(float along, float seed) {
	return cloud(vec2(along * 0.004, seed)) * 9.0 + cloud(vec2(along * 0.031, seed + 0.3)) * 5.0 + cloud(vec2(along * 0.17, seed + 0.6)) * 1.6 - 1.5;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD - vec3(0.0, ground, 0.0);
	vec3 way = normalize(world - CAMERA_POSITION_WORLD);
	float up = max(way.y, 0.0);

	// The sky: a little lighter low down, with a town's light to the northeast.
	float town = exp(-pow(acos(clamp(dot(normalize(way.xz + 0.0001), normalize(vec2(1.0, -0.32))), -1.0, 1.0)) * 1.5, 2.0)) * exp(-up * 6.0);
	vec2 over = way.xz / (up + 0.16);
	float clouds = cloud(over * 0.035 + TIME * 0.0004) * 0.65 + cloud(over.yx * 0.11 - TIME * 0.0005) * 0.35;
	vec3 color = fog * mix(1.75, 0.8, smoothstep(0.0, 0.55, up)) * mix(0.55, 1.5, smoothstep(0.25, 0.75, clouds));
	color += vec3(0.055, 0.030, 0.013) * town * mix(0.45, 1.4, clouds);

	// Trees in two rows, past the road and past the field.
	float side = sign(way.z);
	float along = abs(way.z);
	for (int i = 1; i >= 0; i--) {
		float row = (side > 0.0 ? 42.0 : 38.0) + float(i) * 45.0;
		float reach = (row - side * eye.z) / max(along, 0.0001);
		float tall = trees(eye.x + way.x * reach, side * 0.17 + float(i) * 0.41);
		float at = eye.y + way.y * reach;
		float haze = 1.0 - exp(-reach * THICK);
		float soft = 0.05 + reach * 0.0025;
		color = mix(color, mix(vec3(0.0012, 0.0018, 0.0018), fog * 1.15, haze), smoothstep(tall + soft, tall - soft, at) * exp(-max(reach - 160.0, 0.0) * 0.02));
	}

	// The ground, from where the eye's line meets it.
	if (way.y < 0.0) {
		float reach = eye.y / -way.y;
		vec2 at = eye.xz + way.xz * reach;
		float beyond = abs(at.x);
		float edge = 0.02 + reach * 0.004;
		float road = smoothstep(ROAD_FROM - edge, ROAD_FROM + edge, at.y) * smoothstep(ROAD_TO + 0.7 + edge, ROAD_TO + 0.7 - edge, at.y);
		vec3 land = vec3(0.0030, 0.0042, 0.0034) * (0.5 + cloud(at * 0.05) + 0.6 * cloud(at * 0.31));
		vec3 paved = vec3(0.0042, 0.0046, 0.0052) * (0.7 + 0.6 * cloud(at * 0.4));
		float width = 0.07 + edge * 0.6;
		float line = smoothstep(width, 0.0, abs(at.y - ROAD_FROM - 0.25)) + smoothstep(width, 0.0, abs(at.y - ROAD_TO));
		float middle = smoothstep(width, 0.0, abs(at.y - (ROAD_FROM + ROAD_TO) * 0.5 - 0.12));
		paved += (vec3(0.03) * line + vec3(0.034, 0.018, 0.003) * middle) * exp(-edge * 4.0);
		float lamp = FIRST + APART * max(round((beyond - FIRST) / APART), 0.0);
		float lit = exp(-(pow(beyond - lamp, 2.0) + pow(at.y - 13.0, 2.0)) / 70.0);
		vec3 floor_ = mix(land, paved, road);
		floor_ += floor_ * SODIUM * lit * 16.0;
		color = mix(floor_, fog * 1.15, 1.0 - exp(-reach * THICK));
	}

	// The road's lamps, growing small.
	if (abs(way.x) > 0.25) {
		for (int i = 0; i < 7; i++) {
			vec3 to = vec3(sign(way.x) * (FIRST + APART * float(i)), 7.5, 15.2) - eye;
			float far = length(to);
			float off = length(cross(way, to)); // How wide of the lamp the line passes, in meters.
			float grow = 0.10 + far * 0.0016;
			color += SODIUM * exp(-far * THICK) * (6.0 * exp(-off * off / (grow * grow)) + 0.09 * exp(-off * 0.8));
			// Its post.
			float post = smoothstep(0.09 + far * 0.0006, 0.05, length(to.xz - way.xz * dot(to.xz, way.xz) / dot(way.xz, way.xz)));
			float top = eye.y + way.y * far;
			color = mix(color, fog * (1.0 - exp(-far * THICK)), post * step(top, 7.5) * step(0.0, top) * exp(-far * 0.012));
		}
	}

	color = mix(color, fog, lost);
	// Keeps such dark colors from showing in steps.
	color += (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5) * 0.0011;
	ALBEDO = max(color, vec3(0.0));
}
