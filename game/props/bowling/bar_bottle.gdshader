shader_type spatial;
// A corked, labelled bottle of colored glass, drawn solid. Many can share one MultiMesh: then COLOR is the glass and
// the custom data is label number, how full it is, light from the shelf below, and a turn of the label.

uniform bool many = false;
uniform vec4 glass : source_color = vec4(0.4, 0.2, 0.05, 1.0);
uniform vec4 look = vec4(0.0, 0.8, 0.0, 0.0);
uniform sampler2D labels : source_color, filter_linear_mipmap_anisotropic;
uniform float across = 4.0; // Labels on each side of the sheet.
uniform vec4 label_at; // Bottom, top, half its width as an angle, and radius of the glass there.
uniform vec2 neck; // Where the cap starts, and how tall the bottle is.
uniform float shelf_light = 1.0;
uniform vec3 cap : source_color = vec3(0.7, 0.55, 0.25);

varying vec3 spot;
varying flat vec4 tint;
varying flat vec4 own;

void vertex() {
	spot = VERTEX;
	tint = many ? COLOR : glass;
	own = many ? INSTANCE_CUSTOM : look;
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	float around = mod(atan(spot.x, spot.z) + own.w + PI, TAU) - PI;
	float full = own.y * neck.x;
	bool wet = spot.y < full;
	// Light comes through the middle of the bottle, its sides are dark, and the very edge shines.
	float middle = smoothstep(0.1, 0.95, facing);
	vec3 color = tint.rgb * (wet ? mix(0.12, 0.62, middle) : mix(0.2, 0.42, middle));
	if (!wet) {
		color = mix(color, vec3(0.16, 0.19, 0.18), 0.4);
	}
	color += smoothstep(0.0035, 0.0, abs(spot.y - full)) * tint.rgb * 0.25;
	color += tint.rgb * smoothstep(0.22, 0.05, facing) * 0.35;
	float lit = own.z * shelf_light * exp(-spot.y * 6.5);
	EMISSION = tint.rgb * (lit * mix(0.35, 1.5, middle) + (wet ? 0.05 : 0.02) * middle);
	ALBEDO = color;
	ROUGHNESS = 0.07;
	SPECULAR = 0.7;
	METALLIC = 0.0;
	vec2 on = vec2(around / label_at.z * 0.5 + 0.5, (label_at.y - spot.y) / (label_at.y - label_at.x));
	if (on.x > 0.0 && on.x < 1.0 && on.y > 0.0 && on.y < 1.0) {
		float number = floor(own.x + 0.5);
		vec2 place = vec2(mod(number, across), floor(number / across));
		ALBEDO = texture(labels, (place + clamp(on, 0.004, 0.996)) / across).rgb;
		EMISSION = ALBEDO * (0.05 + 0.10 * lit);
		ROUGHNESS = 0.6;
		SPECULAR = 0.3;
	} else if (spot.y > neck.x) {
		ALBEDO = cap;
		EMISSION = vec3(0.0);
		METALLIC = 0.85;
		ROUGHNESS = 0.35;
	}
}
