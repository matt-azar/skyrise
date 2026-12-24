// Ripples on the touch pool, worked out the same way by its surface and by
// everything under it. PoolTouch sets the rings.

uniform vec4 rings[10]; // x and z in the world, age in seconds, strength.
uniform float water_top = 0.0;
uniform float restless = 1.0;

// How the surface leans at a point. Its height is not needed.
vec2 lean(vec2 at, float time) {
	vec2 sum = vec2(0.0);
	sum += vec2(0.8, 0.6) * cos(dot(at, vec2(0.8, 0.6)) * 9.0 + time * 1.3) * 0.030;
	sum += vec2(-0.6, 0.8) * cos(dot(at, vec2(-0.6, 0.8)) * 14.0 + time * 1.7) * 0.024;
	sum += vec2(0.2, -0.98) * cos(dot(at, vec2(0.2, -0.98)) * 23.0 + time * 2.3 + sin(at.x * 5.0)) * 0.018;
	sum *= restless;
	for (int i = 0; i < 10; i++) {
		if (rings[i].w > 0.0) {
			vec2 way = at - rings[i].xy;
			float away = length(way);
			float front = rings[i].z * 0.42;
			float d = away - front;
			float fade = rings[i].w * exp(-rings[i].z * 1.5) / (1.0 + away * 1.6);
			sum += way / max(away, 0.01) * sin(d * 85.0) * exp(-d * d * 190.0) * fade * smoothstep(0.0, 0.03, away);
		}
	}
	return sum;
}

// How far a thing under water seems to move, seen through the leaning surface.
vec2 bent(vec3 world, vec3 camera, float time) {
	float deep = water_top - world.y;
	if (deep <= 0.0 || camera.y <= water_top) {
		return vec2(0.0);
	}
	vec3 through = mix(world, camera, deep / (camera.y - world.y));
	return lean(through.xz, time) * deep * 0.55;
}
