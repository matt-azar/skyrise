shader_type spatial;
// The painted desert round the Oasis Deck, and the night over it. Upright faces show the
// hills, and level ones only sky. The comet hangs in the south.
render_mode unshaded, shadows_disabled;

#include "pool_water.gdshaderinc"

uniform sampler2D desert_picture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

const vec2 COMET = vec2(5.2, 3.35); // Along the south wall, and above the deck

varying vec3 world;
varying vec3 way;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 at = world - vec3(0.0, ground + 4.0, 0.0);
	vec3 color;
	if (abs(way.y) > 0.6) {
		color = night(at.xz, 1.0);
	} else {
		// Runs on round the corners.
		bool core = at.z < 1.6 && at.x < 8.1;
		float along = core ? at.x - 3.0 : abs(way.z) > 0.6 ? at.x : at.x > 6.0 ? 35.0 - at.z : at.z - 23.0;
		float up = at.y;
		vec3 glow = mix(vec3(0.93, 0.36, 0.20), vec3(0.62, 0.17, 0.24), smoothstep(0.7, 1.5, up));
		glow = mix(glow, vec3(0.20, 0.075, 0.24), smoothstep(1.2, 2.5, up));
		glow = mix(glow, night(vec2(along, up + 3.0), 1.0), smoothstep(2.0, 4.6, up));
		vec3 star = texture(sky_picture, vec2(along, up + 3.0) / 8.0).rgb;
		glow += (star.r * 0.5 + star.g * 1.2) * vec3(0.9, 0.9, 1.0) * smoothstep(1.7, 3.2, up);
		if (!core) {
			// The head, and a tail that spreads up and to the left.
			vec2 p = vec2(along, up) - COMET;
			vec2 axis = normalize(vec2(-0.965, 0.262));
			float t = dot(p, axis);
			float side = abs(dot(p, vec2(-axis.y, axis.x)));
			float spread = 0.05 + max(t, 0.0) * 0.11;
			float tail = exp(-side * side / (spread * spread)) * smoothstep(-0.05, 0.15, t) * exp(-max(t, 0.0) * 0.6) * smoothstep(5.1, 4.2, up);
			tail *= 0.8 + 0.2 * sin(side / spread * 9.0);
			glow += vec3(1.0, 0.80, 0.50) * tail * (0.85 + gold * 1.5) + vec3(2.2, 1.9, 1.4) * exp(-dot(p, p) * 260.0) + vec3(1.0, 0.7, 0.35) * exp(-dot(p, p) * 22.0) * 0.5;
		}
		vec4 land = texture(desert_picture, vec2(along / 28.0, 1.0 - up / 3.0625));
		if (up > 3.0) {
			land.a = 0.0;
		}
		color = mix(glow, land.rgb * 1.15, land.a);
	}
	ALBEDO = color;
}
