shader_type spatial;
// The water in the font, a round sheet. It works out where a look would land on the lead bowl below and
// which candles it mirrors, so it needs no picture of the screen. Everything is in the prop's own meters.
render_mode unshaded, shadows_disabled;

uniform vec4 flames[4]; // Where lights stand above the water, and how bright
uniform float stir = 0.12; // How much it moves: more while it is being filled
varying vec3 place;
varying vec3 eye;

void vertex() {
	place = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec2 p = place.xz;
	vec2 slope = vec2(cos(p.x * 19.0 + TIME * 1.1 + sin(p.y * 13.0)), cos(p.y * 23.0 - TIME * 0.9 + p.x * 7.0)) * 0.05 * stir;
	vec2 off = p - vec2(0.05, 0.0);
	float far = length(off) + 0.001;
	slope += off / far * cos(far * 90.0 - TIME * 14.0) * 0.22 * max(stir - 0.12, 0.0) * exp(-far * 4.0);
	vec3 up = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 way = normalize(place - eye);
	vec3 bent = refract(way, up, 0.752);
	vec2 bottom = p + bent.xz * (0.17 / max(-bent.y, 0.2)); // On the lead, 17 cm down
	float edge = length(bottom) / 0.33;
	vec3 below = mix(vec3(0.085, 0.092, 0.095), vec3(0.030, 0.034, 0.037), smoothstep(0.35, 1.15, edge));
	vec2 q = bottom * 21.0;
	float net = abs(sin(q.x + sin(q.y * 1.3 + TIME * 0.5)) + sin(q.y * 1.1 + sin(q.x * 0.9 - TIME * 0.4)));
	below += vec3(0.022, 0.020, 0.015) * smoothstep(0.4, 0.0, net) * smoothstep(1.1, 0.5, edge);
	vec3 ray = reflect(way, up);
	ray.y = max(ray.y, 0.02);
	vec3 found = mix(vec3(0.05, 0.040, 0.030), vec3(0.17, 0.125, 0.085), pow(1.0 - ray.y, 2.0));
	for (int i = 0; i < 4; i++) {
		vec3 to = flames[i].xyz - place;
		float miss = length(cross(to, ray)) / max(dot(normalize(to), ray), 0.05);
		found += vec3(1.0, 0.62, 0.30) * flames[i].w * (exp(-miss * miss * 700.0) * 2.4 + exp(-miss * miss * 20.0) * 0.16);
	}
	float glance = 0.04 + 0.96 * pow(1.0 - clamp(dot(-way, up), 0.0, 1.0), 4.0);
	ALBEDO = mix(below, found, glance);
}
