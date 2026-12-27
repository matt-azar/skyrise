shader_type spatial;
render_mode unshaded, cull_disabled;
// Gold, lapis and enamel for everything in the great clock. The points' colors say which: green
// the material and blue the ornament, as tools/finale/land/d90.py lists them.
#include "d90_light.gdshaderinc"
#include "res://game/finale/figure_carving.gdshaderinc"
#include "res://game/finale/finale_grain.gdshaderinc"

uniform sampler2D rows : hint_default_black, repeat_enable, filter_linear_mipmap_anisotropic; // Letters, as distances. tools/finale/d90_signs.py.
uniform sampler2D signs : hint_default_black, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float clock = 0.0; // How far the great wheel has turned.
uniform bool turns = false; // Wheels: each copy's custom data are its turn at the start and its speed.
uniform float turned = 0.0; // For a single one.
uniform bool eyes = false; // The sun's face, whose lids move by its UV.
uniform vec2 eye_at = vec2(0.88, 0.16); // The middle of the left one.
uniform float shut : hint_range(0.0, 1.0) = 0.0;
uniform float row = 4.0;
uniform float glow = 0.0;
uniform bool figure = false; // Sculpted people, whose points have only a gray.
uniform vec3 figure_color : source_color = vec3(1.0, 0.63, 0.215);
uniform float figure_metal = 1.0;

varying float raised_; // How raised or hollow the carving is.
varying vec3 carved_facing;
varying vec3 place;
varying vec3 at;
varying vec3 facing;
varying vec3 about; // The way a wheel's lines run here.
varying vec4 own;

const vec3 METAL = vec3(1.0, 0.42, 0.062);

float grain(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float cloud(vec2 p) {
	if (grain_is_read()) {
		return grain_read(p);
	}
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(floor(i + vec2(1, 0) + 0.5)), f.x), mix(grain(floor(i + vec2(0, 1) + 0.5)), grain(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}

// 1 inside a line at 0, as wide as `w`, soft by one dot of the screen. It fades where it would flicker.
float line(float d, float w, float dot_) {
	return (1.0 - smoothstep(w - dot_ * 0.7, w + dot_ * 0.7, abs(d))) * clamp(w * 2.6 / dot_, 0.0, 1.0);
}

float star(vec2 p, float r, float points) {
	float ray = abs(fract(atan(p.x, p.y) / TAU * points + 0.5) - 0.5) * 2.0;
	return (length(p) - r * mix(0.32, 1.0, pow(abs(1.0 - ray), 1.6))) * 0.7;
}

void vertex() {
	own = INSTANCE_CUSTOM;
	raised_ = figure_open(NORMAL, UV2, CUSTOM0.xy).w;
	carved_facing = NORMAL;
	vec3 v = VERTEX;
	place = v;
	if (eyes) {
		v.yz += UV * shut;
	}
	float a = turned + (turns ? own.x + own.y * clock : 0.0);
	mat2 spin = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	if (a != 0.0) {
		v.xy = spin * v.xy;
		NORMAL.xy = spin * NORMAL.xy;
	}
	VERTEX = v;
	at = (MODEL_MATRIX * vec4(v, 1.0)).xyz;
	facing = mat3(MODEL_MATRIX) * NORMAL;
	about = mat3(MODEL_MATRIX) * vec3(-v.y, v.x, 0.0);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 view = normalize(CAMERA_POSITION_WORLD - at);
	if (dot(n, view) < 0.0 && !FRONT_FACING) {
		n = -n;
	}
	int kind = int(COLOR.g * 8.0);
	int ornament = int(COLOR.b * 8.0);
	float open = COLOR.r;
	if (figure) {
		kind = 0;
		ornament = 0;
	}
	vec3 w = abs(n);
	vec2 flat_ = w.z > w.x && w.z > w.y ? at.xy : w.x > w.y ? at.zy : at.xz;
	float dot_ = length(fwidth(flat_)) * 0.7;
	float fine = clamp(1.5 - dot_ * 60.0, 0.0, 1.0);
	float broad = cloud(flat_ * 2.3);
	float lesser = cloud(flat_ * 9.0);
	float soft = broad * 0.5 + lesser * 0.3 + (finale_detail > 0.25 && fine > 0.0 ? cloud(flat_ * 37.0) : 0.5) * 0.2;
	vec3 color = METAL;
	float metal = 1.0;
	float rough = 0.42;
	float ink = 0.0; // Dark lines, engraved and filled.
	vec3 filled = vec3(0.05, 0.025, 0.02);
	if (kind == 1) {
		color = mix(vec3(0.010, 0.030, 0.20), vec3(0.03, 0.10, 0.46), smoothstep(0.3, 0.72, soft));
		vec2 fleck = flat_ * 90.0;
		float chance = grain(floor(fleck));
		color = mix(color, vec3(0.85, 0.6, 0.25), step(0.985, chance) * (1.0 - smoothstep(0.12, 0.34, length(fract(fleck) - 0.5))) * fine * 0.8);
	} else if (kind == 2) {
		color = mix(vec3(0.80, 0.74, 0.62), vec3(0.93, 0.89, 0.80), soft);
	} else if (kind == 3) {
		color = mix(vec3(0.32, 0.018, 0.015), vec3(0.55, 0.05, 0.03), soft);
	} else if (kind == 4) {
		color = vec3(0.06, 0.035, 0.03);
	} else if (kind == 5) {
		color = mix(vec3(0.86, 0.72, 0.52), vec3(0.98, 0.92, 0.80), soft);
	} else if (kind == 6) {
		color = vec3(0.02, 0.25, 0.14);
	} else if (kind == 7) {
		color = vec3(0.62, 0.68, 0.78);
	}
	metal = kind == 0 || kind == 7 ? 1.0 : 0.0;
	rough = metal > 0.5 ? 0.42 : kind == 1 || kind == 3 ? 0.22 : 0.4;
	if (metal > 0.5 && !(figure && figure_metal < 0.5)) {
		// Leaf laid in squares, with its edges showing, and rubbed to the red clay where it stands out.
		vec2 leaf = flat_ / 0.17;
		leaf.x += floor(leaf.y) * 0.37;
		float each = grain(floor(leaf) + 7.0);
		float seam = max(step(fract(leaf.x), 0.045), step(fract(leaf.y), 0.045)) * fine;
		color *= mix(vec3(1.0), vec3(0.92, 0.87, 0.80), clamp(each * 0.45 * fine + soft * 0.35 + seam * 0.4, 0.0, 1.0));
		color = mix(color, vec3(0.45, 0.13, 0.05), smoothstep(0.66, 0.9, soft + seam * 0.12) * 0.25);
		// It lies almost flat: gold is broad, soft reflections, and any finer bend of it reads as the grain of wood.
		n = normalize(n + vec3(broad - 0.5, lesser - 0.5, 0.5 - broad) * 0.05 + (each - 0.5) * 0.012 * fine);
	}
	if (figure) {
		color *= figure_metal > 0.5 ? vec3(1.0) : figure_color / METAL;
		metal = figure_metal;
		rough = mix(0.5, 0.42, metal);
		vec3 up_ = normalize(vec3(MODEL_MATRIX[0].y, MODEL_MATRIX[1].y, MODEL_MATRIX[2].y));
		vec3 cut = normalize(carved_facing) * (dot(n, facing) < 0.0 ? -1.0 : 1.0);
		vec3 was = cut;
		float polish_ = 1.0;
		color = figure_carving(color, 0.0, open, raised_, place, up_, distance(CAMERA_POSITION_WORLD, at), 0.0, cut, polish_, metal);
		n = normalize(n + mat3(MODEL_MATRIX) * (cut - was) / length(MODEL_MATRIX[0]));
		rough += (1.0 - polish_) * 0.2;
	}
	if (eyes) {
		rough = 1.0;
		if (kind == 2) { // The eyes look down into the hall.
			vec2 iris = vec2(abs(place.x), place.y) - eye_at;
			color = mix(color, vec3(0.03, 0.10, 0.42), smoothstep(0.19, 0.17, length(iris)));
			color = mix(color, vec3(0.01), smoothstep(0.085, 0.07, length(iris)));
		}
	}
	vec3 made = vec3(0.0);
	if (ornament == 1) { // Wheels: turned on a lathe, with lines round them and notches between.
		float r = length(place.xy);
		float a = atan(place.y, place.x);
		float e = fwidth(r);
		ink = max(line(abs(fract(r * 1.6) - 0.5) / 1.6, 0.012, e), line(abs(fract(r * 1.6 + 0.06) - 0.5) / 1.6, 0.006, e));
		float notch = 48.0 * max(1.0, floor(r / 2.0));
		float s = (fract(a / TAU * notch) - 0.5) * TAU * r / notch;
		ink = max(ink, line(s, 0.006, e) * step(0.62, fract(r * 1.6 + 0.5)) * step(fract(r * 1.6 + 0.5), 0.92));
		// Its sheen lies in two fans, as on anything turned.
		vec3 along = normalize(about);
		float across = dot(n, along);
		// Between two lines the turner left it a little hollow, so that each band holds one soft light.
		n = normalize(n + normalize(cross(along, n) + vec3(1e-12)) * (0.5 - fract(r * 1.6 + 0.53)) * 0.15);
		rough = 0.5;
		vec3 lamp_ = normalize(vec3(0.25, 0.9, 0.5));
		float fan = pow(abs(1.0 - abs(dot(normalize(view + lamp_), along))), 7.0) * 0.4;
		made = METAL * fan;
	} else if (ornament == 2) { // A net of lozenges with a flower in each.
		vec2 q = place.xy * 1.35;
		vec2 d = vec2(q.x + q.y, q.x - q.y);
		vec2 c = fract(d) - 0.5;
		float e = max(fwidth(d.x), fwidth(d.y));
		float net = max(line(abs(c.x) - 0.5, 0.022, e), line(abs(c.y) - 0.5, 0.022, e));
		vec2 u = vec2(c.x + c.y, c.x - c.y);
		float flower = star(u, 0.27, 8.0);
		float leafed = max(net, 1.0 - smoothstep(-e * 0.6, e * 0.6, flower));
		if (metal > 0.5) {
			ink = leafed * 0.8;
		} else {
			color = mix(color, METAL, leafed);
			metal = leafed;
			rough = mix(rough, 0.4, leafed);
		}
	} else if (ornament == 3) { // Letters.
		vec2 p = UV;
		float which = row;
		if (row > 3.5) {
			p.x = (own.x + UV.x) / 8.0;
		}
		p.y = (which + clamp(p.y, 0.01, 0.99)) * 0.15625;
		vec2 size = fwidth(p) * vec2(8192.0, 1024.0);
		float d = texture(rows, p).r - 0.5;
		float inside = smoothstep(-0.06, 0.06, d / max(1.0, max(size.x, size.y) * 0.18));
		if (inside < 0.4) {
			discard;
		}
	} else if (ornament == 4) { // A sign in its square.
		vec2 cell = floor(UV);
		vec2 p = fract(UV);
		vec2 dx = dFdx(UV);
		vec2 dy = dFdy(UV);
		if (own.z > 0.5) { // This copy has a sign of its own.
			float id = round(own.z) - 1.0;
			cell = vec2(mod(id, 8.0), floor(id / 8.0));
		}
		vec2 middle = (p - 0.5) * 1.28;
		vec2 on = (cell + clamp(middle + 0.5, 0.004, 0.996)) / 8.0;
		float d = textureGrad(signs, on, dx / 6.25, dy / 6.25).r - 0.5;
		float e = max(length(dx), length(dy)) * 512.0;
		float inside = smoothstep(-0.05, 0.05, d / max(1.0, e * 0.12)) * step(max(abs(middle.x), abs(middle.y)), 0.5);
		float r = length(p - 0.5);
		float far = fwidth(r);
		inside = max(inside, line(r - 0.462, 0.004, far));
		if (kind == 2) {
			ink = inside;
			filled = vec3(0.03, 0.05, 0.22);
		} else {
			color = mix(color, METAL, inside);
			metal = inside;
			rough = mix(rough, 0.4, inside);
		}
	} else if (ornament == 5) { // A night sky of gold stars, large and small.
		vec2 q = dot(UV, UV) > 0.0 ? UV : place.xy;
		vec2 p = q * 1.1 + vec2(floor(q.y * 1.1) * 0.5, 0.0);
		vec2 c = fract(p) - 0.5;
		float each = grain(floor(p) + 3.0);
		float e = max(fwidth(q.x), fwidth(q.y)) * 1.1;
		float d = star(c, mix(0.16, 0.26, each), 8.0);
		float little = length(fract(p * 3.0 + 0.5) - 0.5) - 0.05;
		float inside = max(1.0 - smoothstep(-e * 0.6, e * 0.6, d), (1.0 - smoothstep(-e * 2.0, e * 2.0, little)) * 0.8);
		color = mix(color, METAL * 1.1, inside);
		metal = inside;
	} else if (ornament == 6) { // A name.
		float id = round(own.z) - 1.0;
		vec2 on = vec2((mod(id, 4.0) + UV.x) * 0.25, 0.75 + (floor(id / 4.0) + clamp(UV.y, 0.03, 0.97)) / 32.0);
		ink = smoothstep(0.32, 0.56, texture(signs, on).r);
		filled = vec3(0.05, 0.03, 0.03);
		color = vec3(0.90, 0.85, 0.75);
	} else if (ornament == 7) { // Fine rays, pressed into the leaf.
		float a = atan(place.y, place.x) / TAU * 96.0;
		float r = length(place.xy);
		ink = line((fract(a) - 0.5) * TAU * r / 96.0, 0.012, fwidth(r)) * smoothstep(1.9, 2.4, r) * 0.7;
	}
	color = mix(color, filled, ink * 0.85);
	metal *= 1.0 - ink * 0.7;
	float crest;
	float day = d90_day(at, crest);
	vec3 sent = d90_shade(at, n, view, color, metal, rough, open);
	sent += made * mix(0.05, 0.5, day) * open * (1.0 - ink * 0.6);
	if (figure && figure_metal < 0.5) { // The flame shines through marble, also where it is turned from it.
		float far = distance(taper.xyz, at);
		sent += color * CANDLE * taper.w * (0.55 / (1.0 + far * far * 1.6) + 0.10) * mix(0.35, 1.0, open);
	}
	if (kind == 5) { // Light stands in crystal and alabaster.
		float bright;
		int id = int(round(own.z)) - 1;
		bright = own.z > 0.5 ? burning[clamp(id, 0, 23)] : 0.12;
		sent += color * vec3(1.0, 0.68, 0.32) * bright * (0.6 + 1.1 * pow(1.0 - clamp(abs(dot(n, view)), 0.0, 1.0), 1.5));
	}
	ALBEDO = sent + color * glow;
}
