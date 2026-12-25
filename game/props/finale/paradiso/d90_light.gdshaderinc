// The light of the great clock on 90. It has no lamps of the engine: the level's two key lights,
// the twenty-four lamps, the taper in the player's hand, and `wave`, how far from the middle
// of the hall the gold light has come. D90Hall sets all of it for each material.
#include "res://game/finale/finale_light.gdshaderinc"

uniform vec3 home; // The middle of the hall, in the world.
uniform float wave = 0.0;
uniform float burning[24];
uniform vec4 crowns = vec4(0.0, 0.0, 5.74, 6.6); // How far each ring of lights has turned, and how high it is.
uniform vec4 taper = vec4(0.0, 0.0, 0.0, 0.0); // Where in the world, and how bright.
uniform vec4 pale = vec4(0.0); // Where a bell was struck, or the taper lit something: a ring of light that runs outward. w is how strong.
uniform sampler2D room : source_color, repeat_enable, filter_linear_mipmap;

const float APART = 0.5235988; // Between two lamps of a ring.
const vec2 FAR = vec2(11.0, 18.6);
const vec3 CANDLE = vec3(1.0, 0.60, 0.22);

vec3 d90_soul(int ring, float i, out float bright) {
	int id = int(mod(i, 12.0)) + ring * 12;
	bright = burning[id];
	float a = (i + 0.5) * APART + crowns[ring];
	return home + vec3(sin(a) * FAR[ring], crowns[ring + 2], cos(a) * FAR[ring]);
}

// The nearest lamps of each ring. `shine` gets their gleam in something polished.
vec3 d90_lamps(vec3 at, vec3 n, vec3 mirrored, float tight, out vec3 shine) {
	vec3 light = vec3(0.0);
	shine = vec3(0.0);
	vec3 here = at - home;
	float around = atan(here.x, here.z);
	for (int ring = 0; ring < 2; ring++) {
		float i = floor((around - crowns[ring]) / APART);
		float on = fract((around - crowns[ring]) / APART) < 0.5 ? -1.0 : 1.0;
		for (int k = 0; k < 2; k++) {
			float bright;
			vec3 way = d90_soul(ring, i + float(k) * on, bright) - at;
			float far = length(way);
			way /= far;
			vec3 color = CANDLE * bright;
			light += color * clamp(dot(n, way) * 0.75 + 0.25, 0.0, 1.0) * 34.0 / (14.0 + far * far);
			shine += color * pow(max(dot(mirrored, way), 0.0), tight) * tight * 0.35 / (6.0 + far * 0.9);
		}
	}
	vec3 way = taper.xyz - at;
	float far = length(way);
	way /= max(far, 0.01);
	light += CANDLE * taper.w * clamp(dot(n, way) * 0.7 + 0.3, 0.0, 1.0) * (13.0 / (7.0 + far * far) + 0.42 * smoothstep(8.0, 0.0, wave) / (1.0 + far * far / 110.0));
	shine += CANDLE * taper.w * pow(max(dot(mirrored, way), 0.0), tight) * tight * 0.25 / (3.0 + far);
	return light;
}

// 0 in the half shade, 1 where the gold light has come. Its edge is brighter.
float d90_day(vec3 at, out float crest) {
	float far = length(at - home - vec3(0.0, 3.0, 0.0));
	crest = exp(-pow(abs((far - wave + 2.0) * 0.3), 2.0)) * smoothstep(1.0, 8.0, wave) * smoothstep(90.0, 45.0, wave);
	return smoothstep(0.0, 9.0, wave - far);
}

// The same for what is far from every lamp and hardly polished. Low draws the vault with it.
vec3 d90_far(vec3 at, vec3 n, vec3 color, float metal) {
	float crest;
	float day = d90_day(at, crest);
	float ring = exp(-pow(abs((length(at - pale.xyz) - (1.0 - pale.w) * 45.0) * 0.45), 2.0)) * pale.w;
	vec3 light = finale_light(at, n, 1.0, vec2(1.0), 0.25) + CANDLE * (crest * 1.5 + ring * 1.2 + 0.10 * day);
	return color * (light + metal * mix(0.05, 0.45, day));
}

vec3 d90_mirror(vec3 way, float rough) {
	vec2 on = vec2(atan(way.x, -way.z) / TAU + 0.5, acos(clamp(way.y, -1.0, 1.0)) / PI);
	// Where the reflection turns quickly from dot to dot it is read softer, so that it never glitters.
	vec3 across = dFdx(way);
	vec3 down = dFdy(way);
	float wide = max(dot(across, across), dot(down, down)) * 6640.0;
	return textureLod(room, on, max(rough * 5.0, log2(max(wide, 1.0)) * 0.5)).rgb * 2.0;
}

// What a surface sends to the eye: `metal` is gold leaf, which mirrors, against enamel or stone.
vec3 d90_shade(vec3 at, vec3 n, vec3 view, vec3 color, float metal, float rough, float open) {
	float crest;
	float day = d90_day(at, crest);
	vec3 mirrored = reflect(-view, n);
	vec3 shine;
	vec3 lamps = d90_lamps(at, n, mirrored, mix(90.0, 14.0, rough), shine);
	shine /= 1.0 + max(shine.r, 0.0) * 0.9; // Several lamps in one flat wheel would burn it white.
	float ring = exp(-pow(abs((length(at - pale.xyz) - (1.0 - pale.w) * 45.0) * 0.45), 2.0)) * pale.w;
	vec3 light = finale_light(at, n, open, vec2(1.0), 0.25) + (lamps + CANDLE * (crest * 1.5 + ring * 1.2)) * mix(0.45, 1.0, open);
	float edge = pow(1.0 - clamp(dot(n, view), 0.0, 1.0), 4.0);
	// The half shade is blue above and dark below. The gold only glints in it.
	vec3 around = d90_mirror(mirrored, 0.22 + rough * 0.4);
	around *= mix(0.30, 1.35, smoothstep(0.12, 0.85, dot(around, vec3(0.3, 0.6, 0.1)))); // Gold is dark beside its lights.
	vec3 dim = mix(vec3(0.03, 0.03, 0.05), vec3(0.10, 0.13, 0.30), smoothstep(-0.3, 0.9, mirrored.y)) * 0.6 + around * vec3(0.50, 0.36, 0.33);
	vec3 bright = around * 1.55 + vec3(0.07, 0.04, 0.02);
	vec3 seen = mix(dim, bright, day) * mix(0.10, 1.0, open) + shine * open;
	seen /= 1.0 + max(seen.r - 1.2, 0.0) * 0.45; // So does a flat one that mirrors a lamp.
	vec3 gold = color * (seen * 1.05 + light * 0.36);
	vec3 plain = color * light + seen * (0.03 + edge * 0.22) * (1.0 - rough);
	return mix(plain, gold, metal);
}
