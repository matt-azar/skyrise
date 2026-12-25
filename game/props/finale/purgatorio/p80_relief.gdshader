shader_type spatial;
// The white marble of the three stories. A soft light of its own passes along them, so that they seem to move,
// and when the sun comes up, gold runs along the whole wall.
render_mode cull_disabled;
#include "res://game/finale/finale_light.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"
#include "res://game/finale/finale_sides.gdshaderinc"
#include "p80_far.gdshaderinc"

uniform sampler2D marble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D picture : filter_linear_mipmap, repeat_disable; // The light on the stone behind, for `behind`.
uniform bool behind = false;
uniform bool gilded = false;
uniform bool stirs = false; // Banners and smoke. The points' alpha is 1 where they are held.
uniform vec3 color : source_color = vec3(0.93, 0.90, 0.84);
uniform vec3 gold : source_color = vec3(1.0, 0.72, 0.30);
uniform vec3 center; // Of the circle that the wall is a part of, and the height of the terrace.
uniform float radius = 95.0;
uniform vec4 spread = vec4(2.6, -0.05, 41.8, 5.896); // What `picture` covers: from s, y, and how much.
uniform float sun_to = 0.0; // How far along the wall the sun has come.
uniform float passing = 1.0;
uniform float seen_b = 1.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
	if (stirs) {
		float loose = 1.0 - COLOR.a;
		vec3 along = normalize(cross(vec3(0.0, 1.0, 0.0), vec3(at.x - center.x, 0.0, at.z - center.z)) + vec3(1e-12));
		vec3 out_ = cross(along, vec3(0.0, 1.0, 0.0));
		float t = TIME * 1.1 + dot(at, vec3(1.0, 2.0, 1.0)) * 1.4;
		vec3 moved = (along * sin(t * 0.7) * 0.012 + vec3(0.0, sin(t) * 0.02, 0.0) + out_ * sin(t * 1.3) * 0.022) * loose;
		at += moved;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
		facing = normalize(facing + along * cos(t * 1.3) * 0.16 * loose);
	}
}

void fragment() {
	vec2 q = vec2(at.x - center.x, center.z - at.z);
	float s = atan(q.y, q.x) * radius;
	vec3 out_ = normalize(vec3(q.x, 0.0, -q.y));
	vec3 along = vec3(out_.z, 0.0, -out_.x);
	vec3 n = normalize(FRONT_FACING ? facing : -facing);
	vec3 open = COLOR.rgb;
	if (behind) {
		vec2 uv = (vec2(s, at.y - center.y) - spread.xy) / spread.zw;
		open = textureLod(picture, vec2(uv.x, 1.0 - uv.y), 0.0).rgb;
	}
	open.r = mix(behind ? 0.55 : 0.17, 1.0, open.r); // White stone throws light into its own hollows.
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = at * 0.45;
	vec3 view = CAMERA_POSITION_WORLD - at;
	float far = length(view);
	view /= far;
	bool low = finale_detail < 0.25; // On Low, sides and layers that don't show are not read. High and Medium read them all.
	vec3 veins;
	if (low) {
		veins = three(marble, p, sides_that_count(w));
	} else {
		veins = texture(marble, p.zy).rgb * w.x + texture(marble, p.xz).rgb * w.y + texture(marble, p.xy).rgb * w.z;
	}
	vec3 skin = mix(vec3(1.0), veins * 1.25, 0.55) * color;
	// The marks of the chisel, which are only seen from near.
	float gloss;
	float metal = 0.0;
	if (low) {
		skin = carved_low(skin, open.r, 0.0, at - center, vec3(0.0, 1.0, 0.0), far, n);
	} else {
		skin = figure_carving(skin, 0.0, open.r, 0.0, at - center, vec3(0.0, 1.0, 0.0), far, 0.0, n, gloss, metal);
	}
	// Dust and time in the hollows.
	skin *= mix(vec3(0.50, 0.42, 0.36), vec3(1.0), smoothstep(0.17, 0.72, open.r));
	if (behind) {
		skin *= vec3(0.66, 0.62, 0.60); // The ground of the stories is darker, so that who is in them stands out.
	}
	float here = smoothstep(sun_to + 1.6, sun_to - 1.6, s);
	vec3 light = finale_light(at, n, open.r, vec2(open.g * here * 0.72, open.b * seen_b), 0.02);
	light += (finale_ground.rgb * 0.5 + finale_key_a_color.rgb * here * 0.045 + finale_key_b_color.rgb * 0.05) * (0.5 - 0.5 * n.y);
	// The light that passes: from the left, then from the right, a little higher and lower.
	float beat = TIME * 0.16 - s * 0.10;
	vec3 way = normalize(along * -cos(beat) * 1.15 + vec3(0.0, 0.55 + 0.25 * sin(beat * 0.7), 0.0) + out_ * 0.55);
	light += finale_sky.rgb * max(dot(n, way), 0.0) * open.r * open.r * mix(1.05, 0.5, here) * passing;
	vec3 shown;
	if (gilded) {
		vec3 back = reflect(-view, n);
		float mirror = 0.35 + 0.65 * smoothstep(-0.3, 0.8, back.y + dot(back, out_) * 0.4);
		float spot = pow(max(dot(back, normalize(finale_key_a.xyz)), 0.0), 14.0);
		shown = gold * (light * 0.9 + finale_sky.rgb * mirror * 1.1 * open.r + finale_key_a_color.rgb * spot * 0.9 * open.g * here);
	} else {
		// Marble lets a little light through: thin and turned-away parts stay warm.
		float through = pow(abs(1.0 - abs(dot(n, view))), 2.0);
		shown = skin * (light + (finale_key_a_color.rgb * here * open.g * 0.10 + finale_key_b_color.rgb * 0.05) * (0.4 + through) * open.r);
	}
	float past = sun_to - s; // It comes up at once and fades slowly behind.
	float front = (past < 0.0 ? exp(-past * past / 1.2) : exp(-past / 3.6)) * step(0.01, sun_to);
	front *= step(sun_to, 60.0) * open.r;
	shown = mix(shown, gold * mix(gold, vec3(1.0), 0.25) * (0.8 + 2.4 * dot(light, vec3(0.33)) + 1.6 * pow(abs(1.0 - abs(dot(n, view))), 1.5) + 0.9 * max(dot(n, -along), 0.0)), front * 0.85);
	ALBEDO = gilded ? gold * 0.5 : skin;
	ROUGHNESS = gilded ? 0.35 : 0.55;
	SPECULAR = 0.35;
	AO = open.r;
	AO_LIGHT_AFFECT = 0.7;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	EMISSION = shown;
}
