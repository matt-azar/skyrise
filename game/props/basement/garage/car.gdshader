shader_type spatial;
// Every car in the garage. What a corner is made of comes with the mesh: color,
// paint slot (color alpha), roughness and metal (UV) and which lamp it is (UV2).
render_mode cull_disabled;

instance uniform vec4 paint : source_color = vec4(0.5, 0.1, 0.1, 1.0);
instance uniform vec4 second : source_color = vec4(0.9, 0.9, 0.85, 1.0);
instance uniform float dust : hint_range(0.0, 1.0) = 0.6;
instance uniform float wet : hint_range(0.0, 1.0) = 0.0;
instance uniform float rust : hint_range(0.0, 1.0) = 0.2;
// Headlamps, tail lamps, brakes, then the dome lamp.
instance uniform vec4 lamps = vec4(0.0);
// Turn signals, then backing up.
instance uniform vec2 signals = vec2(0.0);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float slot = COLOR.a;
	bool painted = slot > 0.25;
	vec3 base = COLOR.rgb;
	if (slot > 0.75) {
		base *= paint.rgb;
	} else if (painted) {
		base *= second.rgb;
	}
	vec4 speck = texture(grain, at.zy * vec2(0.45, 0.6) + at.x * 0.11);
	vec4 fine = texture(grain, at.xz * 1.9 + at.y * 0.7);
	float rough = UV.x;
	float metal = UV.y;
	// Rust starts low down and where the grain is thick.
	float low = smoothstep(0.75, 0.2, at.y);
	float eaten = rust * smoothstep(1.05 - 0.5 * rust - 0.3 * low, 1.15 - 0.3 * low, speck.r + fine.g * 0.35);
	if (painted || metal > 0.6) {
		base = mix(base, mix(vec3(0.12, 0.045, 0.018), vec3(0.22, 0.09, 0.03), fine.r), eaten);
		rough = mix(rough, 0.95, eaten);
		metal = mix(metal, 0.0, eaten);
	}
	// Dust lies on whatever faces up and hangs on a little everywhere else.
	float settled = smoothstep(0.15, 0.95, up.y) * 0.85 + 0.22 + low * 0.35;
	settled *= mix(0.72, 1.12, speck.g) * mix(0.85, 1.1, fine.b);
	float film = clamp(settled * dust, 0.0, 0.93);
	int lamp = int(UV2.x * 8.0 + 0.5);
	float inside = lamp == 5 ? 0.0 : (lamp == 7 ? 0.3 : 1.0);
	film *= inside;
	ALBEDO = mix(base, vec3(0.235, 0.215, 0.185), film);
	ROUGHNESS = mix(mix(rough, 0.95, film), 0.06, wet * smoothstep(0.2, 0.75, speck.b + 0.35));
	METALLIC = metal * (1.0 - film);
	SPECULAR = 0.5;
	CLEARCOAT = painted ? (1.0 - film) * (1.0 - eaten) * 0.9 : 0.0;
	CLEARCOAT_ROUGHNESS = 0.08;
	float glow = 0.0;
	vec3 hue = COLOR.rgb;
	if (lamp == 1) {
		glow = lamps.x * 9.0;
		hue = vec3(1.0, 0.86, 0.6) * mix(1.0, 0.4, dust);
	} else if (lamp == 2) {
		glow = lamps.y * 1.6 + lamps.z * 6.0;
		hue = vec3(1.0, 0.03, 0.01);
	} else if (lamp == 4) {
		glow = signals.x * 6.0;
		hue = vec3(1.0, 0.33, 0.02);
	} else if (lamp == 5) {
		glow = lamps.w * 3.0;
		hue = vec3(1.0, 0.8, 0.5);
	} else if (lamp == 6) {
		glow = signals.y * 5.0;
		hue = vec3(1.0, 0.93, 0.8);
	}
	EMISSION = hue * glow;
}
