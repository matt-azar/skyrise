shader_type spatial;
render_mode unshaded;
// A dressing room mirror that draws no second picture of the room: it works out where each
// line of sight would land in a plain box of a room behind the player, and paints what
// hangs there. Nobody is in it, only the headdress they have on.
uniform vec3 half_room = vec3(4.6, 1.45, 4.6); // Half the width, half the height, the depth.
uniform vec2 size = vec2(1.0, 0.8);
uniform float bulbs = 1.0;
uniform float worn = 0.0;
uniform vec3 feather : source_color = vec3(0.9, 0.5, 0.3);
uniform vec3 feather_tip : source_color = vec3(1.0, 0.85, 0.6);
varying vec3 at;
varying vec3 eye;

float hash(float n) {
	return fract(sin(n * 91.7) * 43758.5);
}

void vertex() {
	at = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	vec3 way = normalize(at - eye);
	way.z = -way.z; // Back into the room.
	vec3 wall = vec3(way.x > 0.0 ? half_room.x : -half_room.x, way.y > 0.0 ? half_room.y + 0.55 : 0.55 - half_room.y * 1.35, half_room.z);
	vec3 t = (wall - at) / way;
	float near = min(t.x, min(t.y, t.z));
	vec3 hit = at + way * near;
	vec3 seen;
	if (near == t.y) {
		seen = way.y > 0.0 ? vec3(0.07, 0.075, 0.12) : vec3(0.16, 0.09, 0.05) * (0.8 + 0.2 * step(0.5, fract(hit.z * 3.0)));
	} else {
		float along = near == t.x ? hit.z : hit.x;
		seen = vec3(0.09, 0.22, 0.22) * (0.9 + 0.1 * sin(along * 14.0));
		seen = mix(seen, vec3(0.11, 0.06, 0.035), step(hit.y, -0.45));
		if (near == t.z) { // A rail of costumes on the far wall.
			float n = floor(along * 5.5);
			float hem = -0.75 - 0.25 * hash(n + 3.0);
			float soft = smoothstep(0.0, 0.18, fract(along * 5.5)) * (1.0 - smoothstep(0.82, 1.0, fract(along * 5.5)));
			vec3 cloth = 0.5 + 0.5 * cos(6.283 * (hash(n) + vec3(0.0, 0.36, 0.62)));
			float on = step(abs(along), 2.6) * step(hem, hit.y) * step(hit.y, 0.55) * soft;
			seen = mix(seen, mix(cloth, vec3(0.6, 0.3, 0.2), 0.35) * (0.22 + 0.2 * hash(floor(hit.y * 40.0) + n)), on);
			seen = mix(seen, vec3(0.5, 0.4, 0.2), step(abs(along), 2.7) * step(abs(hit.y - 0.6), 0.015));
		}
	}
	seen *= mix(0.35, 1.0, bulbs) * (1.25 - 0.09 * near);
	if (worn > 0.5) { // Straight across from the eyes, twice as far away.
		vec3 back = at + (vec3(eye.xy, eye.z) - at); // The face, on this side.
		float s = eye.z / max(way.z, 0.001);
		vec2 off = (at + way * s).xy - back.xy - vec2(0.0, 0.1);
		float r = length(off);
		float a = atan(off.x, off.y);
		float n = floor((a + 1.5) * 6.0);
		float reach = 0.46 - 0.05 * abs(a) + 0.03 * hash(n);
		float quill = abs(fract((a + 1.5) * 6.0) - 0.5) * 2.0;
		float fan = step(abs(a), 1.5) * step(0.1, r) * step(r, reach) * step(quill, 1.05 - pow(r / reach, 5.0) * 0.8);
		seen = mix(seen, mix(feather, feather_tip, smoothstep(0.15, 0.45, r)) * (0.55 + 0.3 * (1.0 - quill)), fan);
		float band = step(abs(off.x), 0.105) * step(abs(off.y - 0.02 + off.x * off.x * 3.0), 0.022);
		seen = mix(seen, vec3(0.95, 0.72, 0.3), band);
	}
	vec2 rim = size * 0.5 - abs(at.xy);
	float edge = min(rim.x, rim.y);
	seen += vec3(1.0, 0.72, 0.4) * bulbs * 0.16 * exp(-edge * 11.0); // The bulbs' own light in the glass.
	seen = mix(seen, vec3(0.5, 0.52, 0.5), 0.05 + 0.25 * step(edge, 0.012));
	ALBEDO = seen;
}
