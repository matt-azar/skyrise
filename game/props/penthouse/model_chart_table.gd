extends Prop
## The star chart. A and D go through the constellations, and the one chosen
## also lights up overhead when the projector is on. A sextant lies beside it.

const SHEET := Vector2(1.16, 0.74)
const PIXELS := Vector2i(1624, 1036)

var chosen := -1

var _page: SubViewport
var _map: Map
var _station: PropStation


func _ready() -> void:
	_page = SubViewport.new()
	_page.size = PIXELS
	_page.disable_3d = true
	add_child(_page)
	_map = Map.new()
	_map.size = PIXELS
	_page.add_child(_map)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = _page.get_texture()
	paper.roughness = 0.85
	paper.emission_enabled = true
	paper.emission_texture = _page.get_texture()
	paper.emission_energy_multiplier = 0.1
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = SHEET
	quad.material = paper
	part(quad, Vector3(-0.06, 0.853, 0.02)).rotation.x = -PI / 2.0
	_station = station("Read the star chart", "[A] [D]  Constellations   [Esc]  Step back", Vector3(1.0, 0.12, 0.66), Vector3(-0.06, 0.9, 0.05), Vector3(-0.06, 1.62, 0.32), Vector3(-0.06, 0.85, 0.0))
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(func() -> void: choose(-1))
	_sextant()
	_draw_page()


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right") or event.is_action_pressed(&"interact")) - int(event.is_action_pressed(&"left"))
	if step != 0:
		sound("page", Vector3(0, 0.9, 0), -18.0, 1.3)
		choose(posmod(maxi(chosen, 0 if step < 0 else -1) + step, PenthouseSky.STARS.size()))


func choose(which: int) -> void:
	chosen = which
	_draw_page()
	var id: String = "" if which < 0 else PenthouseSky.STARS[which].name
	if is_inside_tree():
		get_tree().call_group(PenthouseProjector.GROUP, &"choose", id)


func _draw_page() -> void:
	_map.chosen = chosen
	_map.queue_redraw()
	_page.render_target_update_mode = SubViewport.UPDATE_ONCE


func _sextant() -> void:
	var stand := pivot(Vector3(0.72, 0.855, -0.12))
	stand.rotation.y = -0.5
	_sextant_parts(stand)
	var take := handle("Take the sextant", Vector3(0.24, 0.26, 0.24), Vector3(0.72, 0.96, -0.12), func(player: Player) -> void:
		var held := Held.new(&"sextant", "Sextant", Vector3(0.2, 0.2, 0.1))
		held.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.2, -0.24, -0.45))
		_sextant_parts(held)
		held.verb = "Take a sight"
		held.on_use = _take_sight
		stand.hide()
		sound("click", Vector3(0.72, 0.9, 0), -14.0, 1.4)
		Hands.of(player).take(held))
	take.name = "Sextant"
	take.used.connect(func(_player: Player) -> void: take.enabled = false)


func _sextant_parts(root: Node3D) -> void:
	var brass := "pent_brass"
	var bow: Array[Vector3] = []
	for i: int in 13:
		var turn := deg_to_rad(-120 + i * 5.0)
		bow.append(Vector3(cos(turn) * 0.17, 0.19 + sin(turn) * 0.17, 0))
	tube(bow, 0.007, brass, root)
	tube([Vector3(0, 0.19, 0), bow[0]], 0.005, brass, root)
	tube([Vector3(0, 0.19, 0), bow[12]], 0.005, brass, root)
	tube([Vector3(0, 0.19, 0.008), Vector3(0.03, 0.02, 0.008)], 0.004, brass, root)
	var scope := cylinder(0.014, 0.1, Vector3(0.05, 0.13, 0.02), brass, root)
	scope.rotation.z = PI / 2.0
	box(Vector3(0.028, 0.034, 0.004), Vector3(0, 0.2, 0.006), "#8aa0a8 m1 r0.05", root)
	box(Vector3(0.024, 0.03, 0.004), Vector3(-0.045, 0.12, 0.006), "#8aa0a8 m1 r0.05", root)
	rounded(Vector3(0.022, 0.09, 0.02), 0.008, Vector3(0.02, 0.09, -0.03), "pent_walnut", root)
	cylinder(0.03, 0.006, Vector3(0, 0.003, 0), brass, root)


## The height of whatever the player looks at, and what A.V. would say of it.
func _take_sight(player: Player) -> void:
	var height := rad_to_deg(player.pitch)
	Sounds.play(player.camera, "penthouse_dial", Vector3(0, -0.1, -0.3), -12.0, 1.3)
	var words_said := "%d° %02d' %s the horizon." % [int(absf(height)), int(fposmod(absf(height), 1.0) * 60.0), "above" if height >= 0.0 else "below"]
	if absf(height) < 2.0:
		words_said += " Level with every other top floor in the city."
	elif height > 55.0:
		words_said += " No star there. There was one."
	elif height < -40.0:
		words_said += " The floor is where it should be."
	Captions.say(player, words_said, 3.5)


## The printed sheet: a round sky, north at the top, and the name of each part.
class Map extends Control:
	const MIDDLE := Vector2(530, 518)
	const RADIUS := 455.0
	const INK := Color("2b3a44")
	const RUST := Color("9a4326")

	var chosen := -1

	func _spot(toward: Vector3) -> Vector2:
		var height := asin(clampf(toward.y, -1.0, 1.0))
		var out := (PI / 2.0 - height) / (PI / 2.0) * RADIUS
		var flat := Vector2(toward.x, toward.z).normalized() # East is right, as the room is.
		return MIDDLE + flat * out

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("e6d9b8"))
		draw_rect(Rect2(Vector2.ONE * 18, size - Vector2.ONE * 36), INK, false, 3.0)
		draw_rect(Rect2(Vector2.ONE * 28, size - Vector2.ONE * 56), INK, false, 1.0)
		var deco := Lettering.font("deco")
		var hand := Lettering.font("hand")
		var serif := Lettering.font("serif")
		draw_circle(MIDDLE, RADIUS + 14, Color("d8c79c"))
		draw_circle(MIDDLE, RADIUS + 14, INK, false, 3.0, true)
		for ring: int in range(1, 7):
			draw_circle(MIDDLE, RADIUS * ring / 6.0, Color(INK, 0.7 if ring == 6 else 0.22), false, 1.5, true)
		for i: int in 72:
			var way := Vector2.from_angle(TAU * i / 72.0)
			draw_line(MIDDLE + way * RADIUS, MIDDLE + way * (RADIUS + 14), INK, 1.5, true)
			if i % 6 == 0:
				draw_line(MIDDLE + way * 40, MIDDLE + way * RADIUS, Color(INK, 0.2), 1.2, true)
		for mark: Array in [["N", Vector2(0, -1)], ["E", Vector2(1, 0)], ["S", Vector2(0, 1)], ["W", Vector2(-1, 0)]]:
			draw_string(deco, MIDDLE + (mark[1] as Vector2) * (RADIUS - 24) + Vector2(-20, 10), mark[0], HORIZONTAL_ALIGNMENT_CENTER, 40, 30, RUST)
		var random := RandomNumberGenerator.new()
		random.seed = 12
		for i: int in 420:
			draw_circle(MIDDLE + Vector2.from_angle(random.randf() * TAU) * sqrt(random.randf()) * RADIUS, random.randf_range(0.8, 2.2), Color(INK, 0.45), true, -1.0, true)
		for i: int in PenthouseSky.STARS.size():
			var group := PenthouseSky.STARS[i]
			var tint := RUST if i == chosen else INK
			for j: int in range(0, (group.lines as Array).size(), 2):
				draw_line(_spot(PenthouseSky.star(group, group.lines[j])), _spot(PenthouseSky.star(group, group.lines[j + 1])), Color(tint, 1.0 if i == chosen else 0.6), 4.0 if i == chosen else 2.0, true)
			for j: int in (group.stars as Array).size():
				draw_circle(_spot(PenthouseSky.star(group, j)), 7.0 if j % 3 == 0 else 5.0, tint, true, -1.0, true)
		draw_string(deco, Vector2(1030, 118), "THE SKY FROM 80", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, INK)
		draw_string(serif, Vector2(1032, 154), "as drawn by A. Voss, there being no other", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
		draw_line(Vector2(1032, 176), Vector2(1570, 176), RUST, 3.0)
		for i: int in PenthouseSky.STARS.size():
			var y := 226.0 + i * 47.0
			if i == chosen:
				draw_rect(Rect2(1024, y - 34, 552, 45), Color(RUST, 0.16))
			draw_string(serif, Vector2(1036, y), "%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(INK, 0.6))
			draw_string(deco, Vector2(1086, y), PenthouseSky.STARS[i].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 31, RUST if i == chosen else INK)
		draw_line(Vector2(1032, 716), Vector2(1570, 716), RUST, 3.0)
		var tale: String = PenthouseSky.STARS[chosen].tale if chosen >= 0 else "Ten figures. Learn them in order and you can find your way back in the dark."
		draw_multiline_string(hand, Vector2(1036, 778), tale, HORIZONTAL_ALIGNMENT_LEFT, 530, 50, 4, Color("25356b"))
