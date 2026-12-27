// What bare metal and foil mirror on the Moon: bright ground below, black sky above. The room's own
// reflections don't know the ground, so what shines works it out here. Shared by the rover and the lander.

uniform float sunlit = 1.0; // 0 in the shade or at night. MoonRover and MoonLander set it.

const vec3 GROUND = vec3(0.50, 0.485, 0.455);

// `way` is where the mirrored ray goes, in the world. `rough` blurs the horizon.
vec3 surroundings(vec3 way, float rough) {
	float wide = 0.05 + rough * 0.55;
	float below = smoothstep(wide, -wide, way.y + 0.02);
	// The ground is brighter away from the sun, which stands in the west, and dim far below in one's own shadow.
	float side = 0.75 + 0.25 * way.x;
	float near = mix(1.0, 0.55, smoothstep(-0.3, -1.0, way.y));
	return GROUND * below * side * near * (0.035 + 0.965 * sunlit);
}
