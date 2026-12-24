class_name CasinoBackBoard
extends Prop
## The Comet Club's board by the cage: what the player has, their best, and which of the
## sixteen stars are lit. It is painted again only when something changes.

const PIXELS := Vector2i(1216, 896)
const SIZE := Vector2(3.0, 2.2)

var _sheet: SubViewport
var _face: Face
var _bulbs: CasinoBulbs


func _ready() -> void:
	_sheet = SubViewport.new()
	_sheet.size = PIXELS
	_sheet.disable_3d = true
	_face = Face.new()
	_face.board = self
	_face.size = PIXELS
	_sheet.add_child(_face)
	add_child(_sheet)
	var enamel := StandardMaterial3D.new()
	enamel.albedo_texture = _sheet.get_texture()
	enamel.emission_enabled = true
	enamel.emission_texture = _sheet.get_texture()
	enamel.emission_energy_multiplier = 0.55
	enamel.roughness = 0.35
	enamel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = enamel
	part(quad, Vector3(0, 1.15, 0.0665))
	var half := Vector2(1.53, 1.13)
	_bulbs = CasinoBulbs.along(self, PackedVector3Array([Vector3(-half.x, 1.15 + half.y, 0.06), Vector3(half.x, 1.15 + half.y, 0.06), Vector3(half.x, 1.15 - half.y, 0.06), Vector3(-half.x, 1.15 - half.y, 0.06)]), 0.12, CasinoBulbs.AMBER, 0.0, 0.015, true)
	handle("Read the Comet Club board", Vector3(3.0, 2.2, 0.06), Vector3(0, 1.15, 0.07), _read)
	show_now()
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var casino := Casino.of(self)
	if casino == null:
		return
	casino.changed.connect(show_now)
	casino.restored.connect(show_now)
	casino.news.connect(func(what: StringName, _about: Dictionary) -> void:
		if what == &"comet":
			_bulbs.chase(6.0))
	show_now()


func show_now() -> void:
	_face.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _read(_player: Player) -> void:
	var lit := 0
	var next := ""
	for id: String in Casino.STARS:
		if Casino.has_star(self, id):
			lit += 1
		elif next.is_empty():
			next = Casino.STARS[id].to_lower()
	if next.is_empty():
		Captions.say(self, "All sixteen. The board has run out of things to ask of you.", 5.0)
	else:
		Captions.say(self, "%d of %d stars. You could %s." % [lit, Casino.STARS.size(), next], 5.0)


class Face extends Control:
	var board: Node3D

	func _draw() -> void:
		var gold := Color("e9c27a")
		var cream := Color("f0e2c0")
		draw_rect(Rect2(Vector2.ZERO, size), Color("101a36"))
		draw_rect(Rect2(18, 18, size.x - 36, size.y - 36), gold, false, 3.0)
		_write("The Comet Club", Vector2(0, 112), 92, gold, "script", size.x)
		var purse := Casino.book(board, "purse")
		var facts: Array[Array] = [["CHIPS", Casino.chips(board)], ["BEST", int(purse.get("best", Casino.START))], ["MARKERS OUT", int(purse.get("markers", 0))]]
		for i: int in 3:
			var left := 60.0 + i * 372.0
			draw_rect(Rect2(left, 146, 352, 132), Color("0a1024"))
			draw_rect(Rect2(left, 146, 352, 132), Color("12595c"), false, 3.0)
			_write(facts[i][0], Vector2(left, 180), 28, Color("6fc7c0"), "sign", 352)
			_write(str(facts[i][1]), Vector2(left, 264), 84, cream, "deco", 352)
		var ids := Casino.STARS.keys()
		for i: int in ids.size():
			var lit := Casino.has_star(board, ids[i])
			var at := Vector2(94 + (i / 8) * 560, 336 + (i % 8) * 65)
			_star(at, 27.0, Color("ffd98a") if lit else Color("3a456a"))
			_write(Casino.STARS[ids[i]], at + Vector2(44, 13), 36, cream if lit else Color("8792b4"), "sign_light")
		_write("SIXTEEN STARS.  IT WILL KNOW WHEN.", Vector2(0, 868), 24, gold, "sign", size.x)

	func _write(line: String, at: Vector2, points: int, tint: Color, font: String, wide := -1.0) -> void:
		draw_string(Lettering.font(font), at, line, HORIZONTAL_ALIGNMENT_CENTER if wide > 0.0 else HORIZONTAL_ALIGNMENT_LEFT, wide, points, tint)

	func _star(at: Vector2, radius: float, tint: Color) -> void:
		var shape := PackedVector2Array()
		for i: int in 16:
			shape.append(at + Vector2.UP.rotated(PI * i / 8.0) * radius * ((1.0 if i % 4 == 0 else 0.58) if i % 2 == 0 else 0.18))
		draw_colored_polygon(shape, tint)
