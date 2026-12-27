shader_type spatial;
// A cornerstone or a baulk of oak, with its letters cut into the face. The sheet of letters has a
// place for each stone: how far the cut leans to the right and up, and how deep it is.
// Made by tools/assets/deep_cornerstone.py.

const vec4 PANEL = vec4(-0.43, 0.17, 0.86, 0.6); // Where letters may be: left, bottom, width, height.
const vec4 SHEET = vec4(-0.535, 0.0, 1.07, 0.885); // Where the lime lay.

uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D letters : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D lime : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 cell; // Which of the letters: column and row, of 2 and 3.
uniform vec3 tint = vec3(1.0);
uniform float roughness = 0.88;

varying vec3 place;
varying vec3 way;
varying flat vec3 right; // The stone's own directions, as the camera sees them.
varying flat vec3 up;

void vertex() {
	place = VERTEX;
	way = NORMAL;
	right = (MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz;
	up = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void fragment() {
	vec3 stone = texture(color, UV).rgb * tint;
	vec3 bent = texture(bumps, UV).xyz * 2.0 - 1.0;
	bent.z = sqrt(max(0.0, 1.0 - dot(bent.xy, bent.xy)));
	vec3 normal = normalize(TANGENT * bent.x + BINORMAL * bent.y + NORMAL * bent.z);

	float front = step(0.13, place.z) * smoothstep(0.3, 0.7, way.z);
	vec2 at = (place.xy - PANEL.xy) / PANEL.zw;
	vec2 inside = step(vec2(0.0), at) * step(at, vec2(1.0));
	// Read outside of any branch, so that the smaller copies are chosen rightly.
	vec2 spot = (cell + vec2(clamp(at.x, 0.003, 0.997), 1.0 - clamp(at.y, 0.003, 0.997))) / vec2(2.0, 3.0);
	vec3 cut = textureGrad(letters, spot, dFdx(at) * vec2(0.5, -0.3333), dFdy(at) * vec2(0.5, -0.3333)).xyz;
	float deep = cut.z * front * inside.x * inside.y;
	vec2 lean = (cut.xy - 0.5) / 0.3 * front * inside.x * inside.y;
	// How deep it is grows to the right where lean.x is above 0, so the cut's side faces that way.
	NORMAL = normalize(normal + right * lean.x + up * lean.y);

	// Dirt has settled in the letters, and lime in the corners that a hand doesn't reach.
	stone *= 1.0 - 0.72 * smoothstep(0.02, 0.5, deep);
	vec2 over = (place.xy - SHEET.xy) / SHEET.zw;
	float was = texture(lime, vec2(over.x, 1.0 - over.y)).a * front;
	vec2 rim = abs(place.xy - vec2(0.0, 0.42)) - vec2(0.44, 0.35);
	float corner = smoothstep(-0.05, 0.0, max(rim.x, rim.y));
	float film = smoothstep(0.35, 0.85, was) * (0.16 + 0.5 * corner) * (1.0 - 0.6 * smoothstep(0.1, 0.6, deep));
	stone = mix(stone, vec3(0.5, 0.47, 0.4), film);

	ALBEDO = stone;
	ROUGHNESS = roughness;
	SPECULAR = 0.35;
	AO = 1.0 - 0.6 * smoothstep(0.1, 0.9, deep);
	AO_LIGHT_AFFECT = 0.6;
}
