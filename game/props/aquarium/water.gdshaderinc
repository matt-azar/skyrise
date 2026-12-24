// Shared by everything under water. Each thing works out how much water lies
// between it and the camera, so the water itself is never drawn.
// Tank.wet() sets all of these.

uniform vec3 box_min;
uniform vec3 box_max;
uniform vec3 hollow_min; // A dry box inside the water, such as the tunnel.
uniform vec3 hollow_max;
uniform vec3 water_color : source_color = vec3(0.05, 0.35, 0.5);
uniform float murk = 0.1; // How much is lost for each meter.
uniform vec3 light_color : source_color = vec3(1.0);
uniform float light_power = 1.0;
uniform float caustics = 0.5;
uniform float gloom = 0.0; // How much darker the water itself gets for each meter down.
uniform float glow = 0.0; // 0 to 1, for things that shine by themselves in the dark.
uniform vec4 lamp = vec4(0.0); // Where a lamp under water is, and how far it reaches.
uniform vec3 lamp_color : source_color = vec3(0.0);

// How much of the line between two points lies inside a box, in meters.
float inside_box(vec3 from, vec3 to, vec3 low, vec3 high) {
	vec3 way = to - from;
	vec3 flat_way = mix(way, vec3(0.00001), lessThan(abs(way), vec3(0.00001)));
	vec3 a = (low - from) / flat_way;
	vec3 b = (high - from) / flat_way;
	vec3 near = min(a, b);
	vec3 far = max(a, b);
	float start = max(max(near.x, near.y), max(near.z, 0.0));
	float end = min(min(far.x, far.y), min(far.z, 1.0));
	return max(end - start, 0.0) * length(way);
}

// The moving net of light a rippled surface throws. 0 to about 1.
float caustic(vec2 at) {
	vec2 p = at * 2.1;
	float time = TIME * 0.55;
	float sum = 0.0;
	for (int i = 0; i < 2; i++) {
		p += vec2(sin(p.y * 1.3 + time), cos(p.x * 1.2 - time * 0.8)) * 0.6;
		float lines = 1.0 - abs(sin(p.x + time * 0.4) * cos(p.y - time * 0.3));
		sum += pow(lines, 5.0);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 1.5;
	}
	return sum * 0.5;
}

// Meters of water between two points, not counting the dry box.
float water_between(vec3 from, vec3 to) {
	return max(inside_box(from, to, box_min, box_max) - inside_box(from, to, hollow_min, hollow_max), 0.0);
}

// The light that reaches a surface, before the water in front of it.
vec3 light_under(vec3 normal, vec3 world) {
	float down = max(box_max.y - world.y, 0.0);
	// Lamps over the tank make up for some of the first few meters.
	down = 3.2 * (1.0 - exp(-down / 3.2)) + max(down - 9.0, 0.0);
	vec3 fade = vec3(2.4, 0.75, 0.55) * murk; // Red goes first.
	vec3 from_above = light_color * light_power * exp(-fade * down);
	float up = normal.y * 0.5 + 0.5;
	vec3 light = from_above * (0.22 + 0.78 * up * up);
	if (caustics > 0.0) {
		light += from_above * caustics * caustic(world.xz + world.y * 0.25) * max(normal.y * 0.7 + 0.3, 0.0) * exp(-down * 0.25);
	}
	if (lamp.w > 0.0) {
		vec3 to_lamp = lamp.xyz - world;
		float away = length(to_lamp);
		float reach = max(1.0 - away / lamp.w, 0.0);
		light += lamp_color * reach * reach * max(dot(normal, to_lamp / max(away, 0.001)) * 0.8 + 0.2, 0.0) * exp(-fade * away);
	}
	return light;
}

// A color seen through this many meters of water.
vec3 veil(vec3 color, vec3 world, vec3 camera, float water) {
	vec3 kept = exp(-vec3(2.4, 0.75, 0.55) * murk * water);
	// Water is brighter near the surface, where the light comes in.
	float height = clamp((mix(camera.y, world.y, 0.7) - box_min.y) / max(min(box_max.y - box_min.y, 6.0), 0.1), 0.0, 1.0);
	vec3 scatter = water_color * light_color * light_power * mix(0.45, 1.25, height);
	scatter *= exp(-gloom * max(box_max.y - mix(camera.y, world.y, 0.35), 0.0));
	return color * kept + scatter * (1.0 - exp(-murk * 1.7 * water));
}

// The color a thing under water has for the camera. All points are in the world.
vec3 underwater(vec3 color, vec3 normal, vec3 world, vec3 camera, vec3 shine) {
	return veil(color * light_under(normal, world) + shine, world, camera, water_between(camera, world));
}

// The surface from below, along a line of sight. Straight up you see out.
// Farther off, it is a mirror of the deep.
vec3 surface_from_below(vec3 way, vec2 at) {
	float open = smoothstep(0.35, 0.85, abs(way.y));
	float ripple = caustic(at * 1.3);
	vec3 sky = mix(water_color * 2.0, vec3(1.0), 0.55) * (0.6 + 1.0 * ripple);
	return mix(water_color * (0.6 + 0.8 * ripple), sky, open) * light_color * light_power;
}
