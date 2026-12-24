// The sky over the chase, shared by the dome and by the sea that mirrors it.
// MobyChaseWorld sets all of these from the day's weather.

uniform vec3 zenith : source_color = vec3(0.1, 0.3, 0.7);
uniform vec3 horizon : source_color = vec3(0.7, 0.8, 0.9);
uniform vec3 sun_color : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 sun_way = vec3(0.3, 0.6, -0.5); // Toward the sun
uniform float sun_glow = 1.0;
uniform float dusk_side = 0.0; // How much of the light on the horizon keeps to the sun's side

vec3 sky_at(vec3 way) {
	float up = max(way.y, 0.0);
	float toward = max(dot(way, sun_way), 0.0);
	vec3 low = horizon * mix(1.0, 0.35 + 0.95 * pow(toward * 0.5 + 0.5, 3.0), dusk_side);
	vec3 c = mix(low, zenith, pow(up, 0.42) * (1.0 - 0.12 * up));
	float t2 = toward * toward, t8 = t2 * t2 * t2 * t2;
	c += sun_color * sun_glow * (0.10 * t2 * t2 + 0.22 * t8 * t8 * t8 * (1.0 - 0.5 * up));
	return c;
}
