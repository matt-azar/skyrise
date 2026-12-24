class_name PenthouseSky
## A.V.'s own constellations. The star projector throws them on the room and the
## chart table prints them, so both always agree.
##
## `at` is [compass bearing, height] in degrees. Stars are in tenths of `size`
## degrees from there, x to the right and y up, and lines join them by number.

const STARS: Array[Dictionary] = [
	{"name": "The Elevator", "at": [0, 48], "size": 1.6, "stars": [[-3, -5], [3, -5], [3, 5], [-3, 5], [0, -5], [0, 5], [0, 7.5]], "lines": [0, 4, 4, 1, 1, 2, 2, 5, 5, 3, 3, 0, 4, 5],
		"tale": "Rises every night. Stops at every floor."},
	{"name": "The Unfinished Drink", "at": [38, 34], "size": 1.7, "stars": [[-4, 5], [4, 5], [0, 0], [0, -5], [-2.5, -5], [2.5, -5], [1.5, 3], [4.5, 7.5]], "lines": [0, 1, 1, 2, 2, 0, 2, 3, 4, 5, 6, 7],
		"tale": "Half full since the last party."},
	{"name": "The Second Chair", "at": [76, 46], "size": 1.7, "stars": [[-3, 6], [-3, 0], [-3, -5], [3, 0], [3, -5], [-1, 6.5]], "lines": [5, 0, 0, 1, 1, 2, 1, 3, 3, 4],
		"tale": "Best seen when nobody is sitting in it."},
	{"name": "The Key", "at": [112, 30], "size": 1.7, "stars": [[-6, 0], [-4.5, 2], [-3, 0], [-4.5, -2], [6, 0], [6, -2.5], [3.5, 0], [3.5, -2]], "lines": [0, 1, 1, 2, 2, 3, 3, 0, 2, 6, 6, 4, 4, 5, 6, 7],
		"tale": "It opens a wall, not a door. Look among the books."},
	{"name": "The Moth", "at": [150, 52], "size": 1.7, "stars": [[0, 3], [0, -3], [-6, 5], [-5, -3], [6, 5], [5, -3], [-1.5, 5.5], [1.5, 5.5]], "lines": [0, 1, 0, 2, 2, 3, 3, 1, 0, 4, 4, 5, 5, 1, 0, 6, 0, 7],
		"tale": "Circles the Lamp and never arrives."},
	{"name": "The Lamp", "at": [184, 32], "size": 1.7, "stars": [[-4, 0], [-2, 5], [2, 5], [4, 0], [0, 0], [0, -6], [-2.5, -6], [2.5, -6]], "lines": [0, 1, 1, 2, 2, 3, 3, 0, 4, 5, 6, 7],
		"tale": "The last one to go out."},
	{"name": "The Telephone", "at": [222, 47], "size": 1.7, "stars": [[-5, 3], [-3, 5], [3, 5], [5, 3], [-1.5, 2], [1.5, 2], [4, -4], [-4, -4]], "lines": [0, 1, 1, 2, 2, 3, 4, 5, 5, 6, 6, 7, 7, 4],
		"tale": "Rings in winter. Let it."},
	{"name": "The Clock", "at": [258, 31], "size": 1.7, "stars": [[0, 6], [4.2, 4.2], [6, 0], [4.2, -4.2], [0, -6], [-4.2, -4.2], [-6, 0], [-4.2, 4.2], [0, 0], [-3.1, 1], [-4.3, -2.5]],
		"lines": [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 0, 8, 9, 8, 10], "tale": "Its hands have never moved."},
	{"name": "The Ivy", "at": [296, 50], "size": 1.7, "stars": [[0, -6], [1, -3], [-1, 0], [1, 3], [0, 6], [4, -1.5], [-4.5, 1.5], [4, 5]], "lines": [0, 1, 1, 2, 2, 3, 3, 4, 1, 5, 2, 6, 3, 7],
		"tale": "Climbs all night. Almost at the balcony."},
	{"name": "The Tower", "at": [331, 29], "size": 1.7, "stars": [[-4, -6], [-4, -2], [-2.5, -2], [-2.5, 3], [-1, 3], [0, 7.5], [1, 3], [2.5, 3], [2.5, -2], [4, -2], [4, -6]],
		"lines": [0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10], "tale": "One bright star near the top. That is us."},
]
const WIDTH := 2048
const HEIGHT := 1024

static var _sheet: ImageTexture


## Which way a star lies: north is -Z and east +X, as in the building.
static func way(bearing: float, height: float) -> Vector3:
	var a := deg_to_rad(bearing)
	var h := deg_to_rad(height)
	return Vector3(sin(a) * cos(h), sin(h), -cos(a) * cos(h))


## The way to one star of a constellation.
static func star(group: Dictionary, number: int) -> Vector3:
	var middle := way(group.at[0], group.at[1])
	var right := middle.cross(Vector3.UP).normalized()
	var up := right.cross(middle)
	var place: Array = group.stars[number]
	var size := tan(deg_to_rad(float(group.size)))
	return (middle + right * float(place[0]) * size + up * float(place[1]) * size).normalized()


## The whole sky unrolled: stars in red, the lines between them in green.
static func sheet() -> ImageTexture:
	if _sheet != null:
		return _sheet
	var image := Image.create_empty(WIDTH, HEIGHT, false, Image.FORMAT_RG8)
	var random := RandomNumberGenerator.new()
	random.seed = 940
	for i: int in 1500:
		var up := random.randf_range(-0.4, 1.0)
		var turn := random.randf() * TAU
		var flat := sqrt(1.0 - up * up)
		_dot(image, Vector3(cos(turn) * flat, up, sin(turn) * flat), random.randf_range(1.0, 2.0), pow(random.randf(), 3.0) * 0.6 + 0.12)
	for group: Dictionary in STARS:
		for i: int in (group.stars as Array).size():
			_dot(image, star(group, i), 4.4 if i % 3 == 0 else 3.4, 1.0)
		var lines: Array = group.lines
		for i: int in range(0, lines.size(), 2):
			var a := star(group, lines[i])
			var b := star(group, lines[i + 1])
			var steps := ceili(a.angle_to(b) * WIDTH / TAU * 1.6)
			for step: int in range(5, steps - 4): # Lines stop short of their stars.
				_dot(image, a.lerp(b, float(step) / steps).normalized(), 1.1, 0.75, 1)
	image.generate_mipmaps()
	_sheet = ImageTexture.create_from_image(image)
	return _sheet


static func _dot(image: Image, toward: Vector3, radius: float, strength: float, channel := 0) -> void:
	var at := Vector2((atan2(toward.x, -toward.z) / TAU + 0.5) * WIDTH, acos(clampf(toward.y, -1.0, 1.0)) / PI * HEIGHT)
	var wide := minf(1.0 / maxf(sqrt(1.0 - toward.y * toward.y), 0.05), 12.0) # Stretched near the top.
	for y: int in range(maxi(floori(at.y - radius), 0), mini(ceili(at.y + radius), HEIGHT - 1) + 1):
		for x: int in range(floori(at.x - radius * wide), ceili(at.x + radius * wide) + 1):
			var off := Vector2((x - at.x) / wide, y - at.y).length() / radius
			if off >= 1.0:
				continue
			var place := Vector2i(posmod(x, WIDTH), y)
			var old := image.get_pixelv(place)
			old[channel] = maxf(old[channel], strength * (1.0 - off * off))
			image.set_pixelv(place, old)
