class_name CasinoKenoPhoto
extends Control
## What the camera on the finish line saw: each horse at the moment the winner crossed.
## There is sometimes one more in the picture than there was on the table.

const PIXELS := Vector2i(900, 560)
const SIZE := Vector2(0.18, 0.112)
const LINE := 640.0

var race := 1
var names: Array[String] = []
var behind: Array[float] = [] # Lengths behind the winner, by horse.
var guest := -1.0 ## Lengths of the extra horse behind the winner; below -50 for none.
var has_guest := false


static func picture(from: Dictionary, parent: Node) -> MeshInstance3D:
	var art := CasinoKenoPhoto.new()
	art.race = int(from.race)
	art.names.assign(from.names)
	art.behind.assign(from.behind)
	art.has_guest = bool(from.get("has_guest", false))
	art.guest = float(from.get("guest", 0.0))
	return CasinoKenoKit.canvas(parent, art, PIXELS, SIZE, 0.18)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("e9e3d2"))
	draw_rect(Rect2(20, 20, 860, 440), Color("6e6b64"))
	var luck := RandomNumberGenerator.new()
	luck.seed = race * 71
	for i: int in 90: # A moving picture through a slit: everything still is a streak.
		var y := luck.randf_range(20, 456)
		draw_rect(Rect2(20, y, 860, luck.randf_range(1, 5)), Color(1, 1, 1, luck.randf_range(0.01, 0.08)) if luck.randf() < 0.5 else Color(0, 0, 0, luck.randf_range(0.02, 0.1)))
	draw_rect(Rect2(LINE - 1.5, 20, 3, 440), Color("f8f4e8"))
	var lanes := behind.size() + int(has_guest)
	for lane: int in lanes: # The far lanes first.
		var horse := lanes - 1 - lane
		var y := 116.0 + lane * (330.0 / lanes)
		if horse >= behind.size():
			_horse(Vector2(LINE - guest * 150.0, y), Color("d2cfc6"), 0)
		elif behind[horse] < 5.0:
			_horse(Vector2(LINE - behind[horse] * 150.0, y), Color("3a3833").lerp(Color("55524b"), float(horse % 3) / 2.0), horse + 1)
	var first := behind.find(0.0)
	var second := 1
	var order := CasinoKenoRace.order(behind)
	second = order[1]
	CasinoKenoKit.write(self, "DESERT COMET RACE BOOK   RACE %d" % race, Vector2(450, 484), 24, "sign_light", Color("2a2824"), 840)
	CasinoKenoKit.write(self, "%d %s,  %s,  %d %s" % [first + 1, names[first].to_upper(), margin(behind[second]), second + 1, names[second].to_upper()], Vector2(450, 522), 30, "sign", Color("2a2824"), 840)


static func margin(lengths: float) -> String:
	if lengths < 0.08:
		return "by a nose"
	if lengths < 0.2:
		return "by a head"
	if lengths < 0.4:
		return "by a neck"
	if lengths < 0.8:
		return "by half a length"
	if lengths < 1.5:
		return "by a length"
	return "by %d lengths" % roundi(lengths)


## A galloping shape whose nose is at a point.
func _horse(nose: Vector2, ink: Color, number: int) -> void:
	var line := func(points: Array, wide: float, paint: Color) -> void:
		var path := PackedVector2Array()
		for point: Vector2 in points:
			path.append(nose + point)
		draw_polyline(path, paint, wide, true)
	var body := PackedVector2Array()
	for i: int in 20:
		body.append(nose + Vector2(-82, 30) + Vector2(cos(TAU * i / 20) * 42, sin(TAU * i / 20) * 17))
	draw_colored_polygon(body, ink)
	line.call([Vector2(-50, 24), Vector2(-28, 2), Vector2(-20, -4)], 17.0, ink)
	line.call([Vector2(-24, -6), Vector2(0, 4)], 12.0, ink)
	line.call([Vector2(-52, 40), Vector2(-26, 54), Vector2(-6, 66)], 7.0, ink)
	line.call([Vector2(-60, 42), Vector2(-42, 62), Vector2(-24, 70)], 6.0, ink)
	line.call([Vector2(-112, 38), Vector2(-130, 56), Vector2(-150, 66)], 8.0, ink)
	line.call([Vector2(-104, 42), Vector2(-118, 62), Vector2(-134, 74)], 6.0, ink)
	line.call([Vector2(-122, 24), Vector2(-142, 22), Vector2(-158, 34)], 7.0, ink)
	if number > 0: # The gray one has nobody up.
		line.call([Vector2(-84, 14), Vector2(-66, -8)], 15.0, ink.darkened(0.3))
		draw_circle(nose + Vector2(-54, -18), 9.0, ink.lightened(0.25))
		draw_rect(Rect2(nose + Vector2(-98, 16), Vector2(26, 24)), Color("e4dfd0"))
		CasinoKenoKit.write(self, str(number), nose + Vector2(-85, 28), 24, "bold", Color("1c1a17"))
