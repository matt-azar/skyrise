class_name PierStoryCardSheet
extends MeshInstance3D
## A rider's card as it is now. It draws itself again when the player has ridden something.
## It faces +Z.

const DOTS := Vector2i(400, 680)

var _view := SubViewport.new()
var _face := Face.new()
var _shown := -1
var _wait := 0.0


func _init(tall := 0.17) -> void:
	name = "CardSheet"
	var quad := QuadMesh.new()
	quad.size = Vector2(tall * DOTS.x / DOTS.y, tall)
	_view.size = DOTS
	_view.disable_3d = true
	_view.add_child(_face)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.85
	paper.albedo_texture = _view.get_texture()
	paper.emission_enabled = true
	paper.emission_texture = _view.get_texture()
	paper.emission_energy_multiplier = 0.12
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paper
	mesh = quad


## How many boxes are punched on the card.
func punched() -> int:
	return _face.punched.size()


static func ridden(from: Node) -> Array[String]:
	var pier := Pier.of(from)
	var made: Array[String] = []
	for id: String in Pier.CARD:
		if pier != null and pier.has_ridden(id):
			made.append(id)
	return made


func refresh() -> void:
	if Pier.of(self) == null: # Off the pier, it stays as it was.
		return
	var now := ridden(self)
	if now.size() == _shown:
		return
	_shown = now.size()
	_face.punched = now
	_face.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _ready() -> void:
	refresh()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.4
		refresh()


class Face extends Control:
	var punched: Array[String] = []

	func _init() -> void:
		size = Vector2(DOTS)
		custom_minimum_size = size

	func _draw() -> void:
		var paper := Color("dfcda0")
		var ink := Color("2a3752")
		var coral := Color("a8503f")
		draw_rect(Rect2(Vector2.ZERO, size), paper)
		for i: int in 60: # Foxing
			var luck := hash(i * 7919)
			draw_circle(Vector2(luck % 400, (luck / 400) % 680), 2.0 + luck % 9, Color(0.5, 0.33, 0.14, 0.05))
		draw_rect(Rect2(12, 12, 376, 656), ink, false, 4.0)
		draw_rect(Rect2(20, 20, 360, 92), coral)
		_line("CLOUD PIER", "deco", 200, 66, 50, Color("f0e2bd"))
		_line("RIDER'S CARD", "sign", 200, 100, 26, Color("f0e2bd"))
		var y := 124.0
		for id: String in Pier.CARD:
			draw_line(Vector2(22, y + 50), Vector2(378, y + 50), Color(ink, 0.45), 2.0)
			draw_string(Lettering.font("sign"), Vector2(34, y + 36), Pier.CARD[id], HORIZONTAL_ALIGNMENT_LEFT, 272, 31, ink)
			var middle := Vector2(344, y + 25)
			if punched.has(id):
				var tilt := (hash(id) % 7 - 3) * 1.0
				draw_circle(middle + Vector2(tilt, 1), 17, Color("f7eccb"))
				draw_circle(middle + Vector2(tilt - 1.5, -0.5), 15.5, Color("241a14"))
			else:
				draw_arc(middle, 16, 0, TAU, 32, Color(ink, 0.6), 2.0, true)
				_line("+", "sign_light", 344, y + 36, 28, Color(ink, 0.35))
			y += 50.0
		_line("FULL CARDS TO THE BOOTH" if punched.size() < Pier.CARD.size() else "FULL!  TO THE BOOTH!", "sign", 200, 656, 24, coral)

	func _line(text: String, font: String, x: float, y: float, points: int, color: Color) -> void:
		draw_string(Lettering.font(font), Vector2(x - 190, y), text, HORIZONTAL_ALIGNMENT_CENTER, 380, points, color)
