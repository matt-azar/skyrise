extends Prop
## What the hall sees of Crater Nine: two dark windows and the sign. It stands
## at the middle of the floor, like the course.

const Painter := preload("res://game/props/mall/golf/painter.gd")
const GolfScenery := preload("res://game/props/mall/golf/scenery.gd")


func _ready() -> void:
	var p := Painter.new()
	# South windows: a crater, somebody golfing, and most of the solar system.
	_ground(p, 7.35, 14.6)
	GolfScenery.astronaut(p, Vector3(-10.6, 0.16, 12.9), 1.75, 172.0, 0.55)
	for planet: Array in [[Vector3(-10.68, 2.05, 8.35), 0.3, ["#5a1a6a", "#ff4fa8", "#ffb0d0", "#ff4fa8", "#a02a80"], true], [Vector3(-10.66, 1.25, 9.6), 0.17, ["#1a5a9a", "#35f0e4", "#e8ffff", "#2a8ac0"], false],
			[Vector3(-10.7, 2.25, 10.1), 0.12, ["#c8a030", "#ffe45e"], false], [Vector3(-10.68, 2.2, 13.4), 0.2, ["#8a2020", "#ff7a50", "#ffd0a0", "#ff5a4a"], true]]:
		_planet(p, planet)
	for i: int in 9: # A ball on its way into the crater.
		var part_way := i / 8.0
		p.ball(Vector3.ONE * (0.02 + 0.035 * part_way), Vector3(-10.6, 0.55 + sin(part_way * PI * 0.9) * 1.1, 11.9 - part_way * 2.9), "#8dff4a", 0.4 + 0.8 * part_way, 10)
	# North window: the rocket, and a flag.
	_ground(p, -4.05, -1.15)
	_planet(p, [Vector3(-10.68, 2.1, -1.9), 0.33, ["#401a8a", "#a06bff", "#ff8fc0", "#ffd0e8", "#a06bff"], true])
	p.lathe([Vector2(0.0, 0.1), Vector2(0.13, 0.1), Vector2(0.19, 0.5), Vector2(0.18, 1.0), Vector2(0.1, 1.45), Vector2(0.0, 1.65)], Vector3(-10.62, 0.2, -3.2), "#f0f2ff", 0.85, 18)
	p.rod(0.06, 0.02, Vector3(-10.44, 1.15, -3.2), "#35f0e4", 1.0, Vector3(0, 0, 90), 16)
	for i: int in 3:
		p.prism(PackedVector2Array([Vector2(0.12, 0.1), Vector2(0.3, -0.12), Vector2(0.3, 0.2), Vector2(0.18, 0.6)]), 0.03, Vector3(-10.62, 0.25, -3.2), "#ff4fa8", 1.0, Vector3(0, 120.0 * i + 90.0, 0))
	p.rod(0.01, 1.1, Vector3(-10.55, 0.75, -2.35), "#dfe4ff", 0.8, Vector3.ZERO, 6)
	p.box(Vector3(0.01, 0.26, 0.4), Vector3(-10.55, 1.17, -2.56), "#ffb52e")
	_stars(p)
	for back: Vector2 in [Vector2(14.68, -9.0), Vector2(-1.03, 3.5)]: # The same hills as inside.
		var long := 7.4 if back.x > 0.0 else 3.14
		part(Painter.sheet(Vector3(-10.84, 0, back.x), Vector3(0, 0, -long), Vector3.UP * 3.0, Painter.material("mural", "window"), Vector2(back.y, 0)), Vector3.ZERO)
	_posters(p)
	_sign(p)
	part(p.commit(Painter.material("paint", " always")), Vector3.ZERO)
	for word: Array in [["CRATER", 0.5, 6.42, "ff8fc0"], ["NINE", 0.5, 3.72, "58e0d8"]]:
		_word(word[0], word[1], Vector3(-10.07, 3.3, word[2]), Color(String(word[3])) * 1.5, "round")
	_word("MINIATURE GOLF  *  IN THE DARK  *  ON THE MOON", 0.105, Vector3(-10.07, 2.93, 4.8), Color("ffd890"), "bold")
	_word("9", 0.4, Vector3(-10.5, 1.17, -2.56) + Vector3(0.0, 0, 0), Color("1a1436"), "round")
	_word("CRATER NINE", 0.24, Vector3(-10.07, 3.0, -6.2), Color("ff8fc0") * 1.5, "round")
	_word("BACK WAY IN", 0.09, Vector3(-10.07, 2.77, -6.2), Color("58e0d8"), "bold")
	for note: Array in [["THE ONLY COURSE IN THE CITY\nWITH ONE-SIXTH THE CROWDS", 0.085, Vector3(-10.35, 0.62, 13.35), "ffd890"], ["9 HOLES.  1 IS SERIOUS.", 0.1, Vector3(-10.35, 0.55, 8.6), "9ff8f0"], ["WE HAVE LAUNCH", 0.11, Vector3(-10.35, 0.52, -2.6), "9ff8f0"]]:
		_word(note[0], note[1], note[2], Color(String(note[3])), "round")


## Travel posters on the inside of the front wall.
func _posters(p: Painter) -> void:
	var made: Array[Array] = [
		[-9.35, "THE MOON", "BRING A SWEATER", "#ff4fa8", ["#fff0c0", "#d8c080", "#fff0c0"], "#a06bff"],
		[-10.6, "MARS", "MOSTLY PARKING", "#ffb52e", ["#8a2020", "#ff5a4a", "#ff9a6a", "#c03a30"], "#ff5a4a"],
		[-11.85, "SATURN", "RING FIRST", "#35f0e4", ["#c08a30", "#ffd890", "#ffb52e", "#ffe8b0", "#c08a30"], "#1c8a86"],
		[-13.1, "NOWHERE", "NONSTOP, DAILY", "#a06bff", ["#000000", "#000000"], "#ff7a50"],
	]
	for poster: Array in made:
		var at := Vector3(-10.33, 1.75, poster[0])
		p.box(Vector3(0.03, 1.36, 0.96), at, poster[3], 0.9)
		p.box(Vector3(0.036, 1.3, 0.9), at, "#160f38")
		_flat(p, at + Vector3(-0.02, 0.17, 0), 0.27, poster[4])
		p.lathe([Vector2(0.315, 0.0), Vector2(0.3, 0.004), Vector2(0.285, 0.0)], at + Vector3(-0.02, 0.17, 0), poster[5], 1.0, 40, Vector3(0, 0, 90))
		var hills := PackedVector2Array([Vector2(-0.45, 0)])
		for i: int in 10:
			hills.append(Vector2(-0.45 + i * 0.1, 0.09 + 0.07 * absf(sin(i * 2.3 + float(poster[0])))))
		hills.append(Vector2(0.45, 0))
		p.prism(hills, 0.006, at + Vector3(-0.02, -0.35, 0), poster[5], 0.7, Vector3(0, 90, 0))
		for line: Array in [[poster[1], 0.15, 0.55, Color(String(poster[3]))], [poster[2], 0.068, -0.48, Color("f0f2ff")]]:
			var label := words(line[0], line[1], at + Vector3(-0.026, line[2], 0), line[3], "deco" if line[1] > 0.1 else "bold")
			label.rotation.y = -PI / 2.0
			label.double_sided = false


func _flat(p: Painter, at: Vector3, size: float, colors: Array) -> void:
	_disc(p, at, size, colors, 0.004)


func _word(text: String, size: float, at: Vector3, tint: Color, font: String) -> void:
	var label := words(text, size, at, tint, font)
	label.rotation.y = PI / 2.0
	label.double_sided = false


func _ground(p: Painter, from: float, to: float) -> void:
	var long := to - from
	p.box(Vector3(0.5, 0.2, long), Vector3(-10.62, 0.1, from + long / 2.0), "#2a1c5a")
	for i: int in 3:
		var at := Vector3(-10.58, 0.2, from + long * (i + 0.6) / 3.4)
		p.lathe([Vector2(0.17, 0.0), Vector2(0.12, 0.035), Vector2(0.1, 0.0)], at, "#a06bff", 0.8, 20)


func _planet(p: Painter, planet: Array) -> void:
	var size: float = planet[1]
	p.globe(minf(size, 0.22), planet[0], planet[2], Vector3(12, 0, 20), 20) if size < 0.2 else _disc(p, planet[0], size, planet[2])
	if planet[3]:
		for ring: Array in [[1.35, 1.5, 0.6], [1.55, 1.85, 1.0]]:
			var path: Array[Vector3] = []
			for i: int in 41:
				var a := TAU * i / 40.0
				var y := sin(a) * size * 0.28
				var z := cos(a) * size * lerpf(ring[0], ring[1], 0.5)
				path.append((planet[0] as Vector3) + Vector3(0.05 + sin(a) * -0.09, y * 0.94 + z * 0.34, z * 0.94 - y * 0.34))
			p.tube(path, size * 0.04, planet[2][2], ring[2], 6)


## A big planet in a shallow window: a globe pressed flat.
func _disc(p: Painter, at: Vector3, size: float, colors: Array, thick := 0.05) -> void:
	for i: int in colors.size():
		var from := PI * i / colors.size() - PI / 2.0
		var to := PI * (i + 1) / colors.size() - PI / 2.0
		var shape := PackedVector2Array()
		for j: int in 7:
			var a := lerpf(from, to, j / 6.0)
			shape.append(Vector2(cos(a), sin(a)) * size)
		for j: int in 7:
			var a := lerpf(to, from, j / 6.0)
			shape.append(Vector2(-cos(a), sin(a)) * size)
		var clean := PackedVector2Array()
		for point: Vector2 in shape:
			if clean.is_empty() or clean[-1].distance_to(point) > 0.002:
				clean.append(point)
		if clean[0].distance_to(clean[-1]) < 0.002:
			clean.remove_at(clean.size() - 1)
		p.prism(clean, thick, at, colors[i], 0.95, Vector3(18, 90, 0))


func _stars(p: Painter) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i: int in 70:
		var z := random.randf_range(7.4, 14.5) if i < 50 else random.randf_range(-4.0, -1.2)
		var size := random.randf_range(0.012, 0.035)
		p.prism(Painter.star(size, 0.35, 4), 0.004, Vector3(-10.79, random.randf_range(0.9, 2.65), z), "#ffffff", random.randf_range(0.5, 1.2), Vector3(0, 90, 0))


func _sign(p: Painter) -> void:
	# The O in the middle: a moon with a flag in it.
	p.rod(0.3, 0.05, Vector3(-10.07, 3.33, 4.72), "#fff0c0", 0.95, Vector3(0, 0, 90), 40)
	for crater: Vector3 in [Vector3(0.1, 0.12, 0.07), Vector3(-0.14, 0.02, 0.09), Vector3(0.06, -0.15, 0.06), Vector3(-0.08, -0.2, 0.04), Vector3(0.2, -0.04, 0.045)]:
		p.rod(crater.z, 0.054, Vector3(-10.07, 3.33 + crater.y, 4.72 + crater.x), "#d8c080", 0.8, Vector3(0, 0, 90), 20)
	for half: Array in [[3.1, 0], [6.5, 0]]:
		p.tube([Vector3(-10.08, 2.845, half[0]), Vector3(-10.08, 2.845, 4.8)] as Array[Vector3], 0.012, "#58e0d8", 1.3, 6)
