shader_type spatial;
// What Pip saw: a blue day, a calm sea "like gold-beater's skin hammered out to the
// extremest", nobody on it, and the ringed horizon going outward. It is drawn on a small ball
// around the eye while the player drifts, and at no other time.
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float day = 0.0; // How much of it shows
uniform float ring = 0.0; // How far the horizon has gone out, 0 to 1
uniform float gone = 0.0; // How far off the ship is, 0 to 1
uniform float under = 0.0; // How much of the eye is under the surface again
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

varying vec3 way_out;

void vertex() {
	way_out = mat3(MODEL_MATRIX) * VERTEX;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec3 way = normalize(way_out);
	float dip = mix(-0.13, -0.006, ring) + 0.012 * sin(TIME * 0.7);
	vec3 sun = normalize(vec3(0.35, 0.42, 1.0));
	float to_sun = max(dot(way, sun), 0.0);
	vec3 sky = mix(vec3(0.62, 0.76, 0.86), vec3(0.09, 0.27, 0.62), pow(clamp(way.y * 1.25 + 0.06, 0.0, 1.0), 0.55));
	sky += vec3(1.0, 0.82, 0.5) * (pow(to_sun, 700.0) * 6.0 + pow(to_sun, 14.0) * 0.22);
	float down = max(dip - way.y, 0.0);
	vec2 at = way.xz / (down + 0.012) * 0.35;
	float fade = exp(-length(at) * 0.045);
	vec2 slope = (texture(grain, at * 0.16 + TIME * 0.008).gb + texture(grain, at.yx * 0.11 - TIME * 0.006).gb - 1.0) * (0.25 + 0.75 * fade);
	float glade = pow(max(1.0 - abs(atan(way.x, way.z) - atan(sun.x, sun.z)) * 0.9, 0.0), 3.0);
	float sparks = smoothstep(0.32, 0.9, slope.x + slope.y + 0.55 * glade) * glade;
	vec3 sea = mix(vec3(0.015, 0.16, 0.30), vec3(0.30, 0.50, 0.62), exp(-down * 5.0) * 0.8 + slope.y * 0.25);
	sea += vec3(1.0, 0.76, 0.36) * (sparks * 1.6 + glade * 0.16);
	vec3 color = mix(sky, sea, smoothstep(0.0, 0.004, dip - way.y));
	// The ship, hull down, not turning round.
	vec2 ship = vec2(atan(way.x, -way.z) + 0.5, way.y - dip) / mix(0.055, 0.009, gone);
	float sails = 0.0;
	for (int i = -1; i <= 1; i++) {
		vec2 s = ship - vec2(float(i) * 0.62, 0.0);
		sails = max(sails, step(abs(s.x), 0.27 - 0.13 * s.y) * step(0.12, s.y) * step(s.y, 1.25 + 0.2 * float(i == 0)));
	}
	sails = max(sails, step(abs(ship.x), 1.1 - 0.4 * (0.14 - ship.y)) * step(0.0, ship.y) * step(ship.y, 0.14));
	color = mix(color, mix(vec3(0.33, 0.36, 0.38), sky, 0.25 + 0.5 * gone), sails);
	color = mix(color, vec3(0.02, 0.16, 0.20) * (0.35 + max(way.y, 0.0)), under);
	ALBEDO = color;
	ALPHA = day;
}
