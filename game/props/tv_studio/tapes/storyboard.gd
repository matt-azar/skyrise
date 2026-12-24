extends Prop
## Eight cards for the last episode of "Last Floor". Trade them around: the
## story ends wherever you leave it.

const ACROSS := 4
const CARD := Vector2(0.56, 0.42)
const STEP := Vector2(0.63, 0.5)
const MIDDLE := Vector3(0, 1.52, 0.04)
## What each card says, and what the show is about if it comes last.
const LINES: Array[Array] = [
	["She takes the elevator up.", "It ends as it began. The network will want a second season."],
	["A party. Everyone stops.", "It ends with everybody looking at you."],
	["Same party, one floor down.", "It ends one floor too low."],
	["A television, already on.", "It ends with a television in an empty room. Hm."],
	["On it: a tower, one light.", "It ends outside, looking up."],
	["She waves. It waves back.", "It ends with somebody being polite. Test audiences wept."],
	["The star goes down.", "It ends at dusk. They all do."],
	["Nobody is in the elevator.", "It ends without her. This was the version that aired."]]

var order: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7]
var spot := 0
var picked := -1

var _cards: Array[Node3D] = []
var _ring: Node3D
var _station: PropStation
var _sheet: SubViewport


func _ready() -> void:
	remember()
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(1536, 576)
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_sheet)
	_sheet.add_child(StoryCards.new())
	for i: int in 8:
		var card := pivot(Vector3.ZERO)
		card.rotation.z = (float(hash(i) % 100) / 100.0 - 0.5) * 0.05
		var quad := QuadMesh.new()
		quad.size = CARD
		var paper := StandardMaterial3D.new()
		paper.albedo_texture = _sheet.get_texture()
		paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		paper.uv1_scale = Vector3(0.25, 0.5, 1)
		paper.uv1_offset = Vector3((i % 4) * 0.25, (i / 4) * 0.5, 0)
		paper.roughness = 0.85
		paper.emission_enabled = true
		paper.emission_texture = _sheet.get_texture()
		paper.emission_energy_multiplier = 0.1
		quad.material = paper
		part(quad, Vector3.ZERO, card)
		ball(0.012, Vector3(0, CARD.y / 2.0 - 0.02, 0.006), ["#c9652a r0.3", "#2f6f73 r0.3", "#c79a3a r0.3"][i % 3], card)
		_cards.append(card)
	_ring = pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		box(Vector3(CARD.x + 0.03, 0.012, 0.004), Vector3(0, side * (CARD.y / 2.0 + 0.008), 0), "#ffae3c g2.5", _ring)
		box(Vector3(0.012, CARD.y + 0.03, 0.004), Vector3(side * (CARD.x / 2.0 + 0.008), 0, 0), "#ffae3c g2.5", _ring)
	_ring.hide()
	_station = station("Rearrange the story", "[W] [A] [S] [D]  Choose a card      [E]  Lift it, then trade      [Esc]  Leave it so",
			Vector3(2.5, 1.0, 0.08), MIDDLE, Vector3(0, 1.52, 1.4), MIDDLE)
	_station.began.connect(func() -> void: _ring.show())
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	_show(true)


func capture() -> Variant:
	return order


func restore(state: Variant) -> void:
	var saved: Array[int] = []
	for card: Variant in state as Array:
		saved.append(int(card))
	var sorted := saved.duplicate()
	sorted.sort()
	if sorted == ([0, 1, 2, 3, 4, 5, 6, 7] as Array[int]):
		order = saved
	_show(true)


func _stop() -> void:
	_ring.hide()
	picked = -1
	_show()
	Captions.say(self, LINES[order[7]][1], 4.5)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		spot = (spot + 1) % 8
	elif event.is_action_pressed(&"left"):
		spot = (spot + 7) % 8
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		spot = (spot + ACROSS) % 8
	elif event.is_action_pressed(&"interact"):
		if picked < 0:
			picked = spot
		else:
			var card := order[picked]
			order[picked] = order[spot]
			order[spot] = card
			picked = -1
		sound("page", MIDDLE, -12.0, 1.4)
	else:
		return
	_show()


func _place(i: int) -> Vector3:
	return MIDDLE + Vector3((i % ACROSS - 1.5) * STEP.x, (0.5 - i / ACROSS) * STEP.y, 0)


func _show(instant := false) -> void:
	_ring.position = _place(spot) + Vector3(0, 0, 0.012)
	for i: int in 8:
		var goal := _place(i) + Vector3(0, 0, 0.09 if i == picked else 0.0)
		if instant:
			_cards[order[i]].position = goal
		else:
			create_tween().tween_property(_cards[order[i]], "position", goal, 0.25).set_trans(Tween.TRANS_SINE)


## Marker sketches, one cell for each card.
class StoryCards extends TapeArt:
	func _init() -> void:
		size = Vector2(1536, 576)

	func _process(_delta: float) -> void:
		pass

	func _draw() -> void:
		for i: int in 8:
			draw_set_transform(Vector2((i % 4) * 384, (i / 4) * 288), 0, Vector2(0.8, 0.8))
			draw_rect(Rect2(0, 0, 480, 360), Color("#efe6d0"))
			var inner := Rect2(22, 20, 436, 254)
			draw_rect(inner, Color("#dccfae"))
			_sketch(i)
			draw_rect(inner, INK, false, 4)
			words(LINES[i][0], Vector2(240, 325), 34, Color("#25356b"), "hand")
		draw_set_transform(Vector2.ZERO)

	func _sketch(i: int) -> void:
		match i:
			0, 7:
				draw_rect(Rect2(150, 44, 180, 226), Color("#8a8478"))
				draw_rect(Rect2(172, 60, 136, 210), Color("#e8c880"))
				for side: float in [150.0, 296.0]:
					draw_rect(Rect2(side, 60, 34, 210), Color("#5b5e63"))
				draw_line(Vector2(240, 34), Vector2(240, 20), INK, 4)
				if i == 0:
					_woman(Vector2(240, 268), 1.0)
			1, 2:
				draw_rect(Rect2(24, 200, 432, 72), Color("#a87044"))
				for k: int in 5:
					draw_circle(Vector2(70 + k * 84, 48 + (k % 2) * 14), 13, [ORANGE, MUSTARD, TEAL][k % 3])
				for k: int in 6:
					var x := 70.0 + k * 68.0
					draw_rect(Rect2(x - 15, 128, 30, 96), [NAVY, TEAL, ORANGE][k % 3])
					draw_circle(Vector2(x, 112), 17, Color("#e8d0a8"))
				if i == 2:
					draw_line(Vector2(34, 40), Vector2(34, 230), Color("#b03020"), 6)
					draw_colored_polygon([Vector2(34, 256), Vector2(22, 228), Vector2(46, 228)], Color("#b03020"))
			3:
				draw_rect(Rect2(24, 210, 432, 62), Color("#4a3a5e"))
				draw_rect(Rect2(150, 90, 180, 128), Color("#8a5a34"))
				draw_rect(Rect2(164, 102, 126, 100), Color("#cfe0ff"))
				draw_colored_polygon([Vector2(164, 202), Vector2(290, 202), Vector2(360, 270), Vector2(90, 270)], Color(0.8, 0.88, 1.0, 0.35))
			4:
				blend(Rect2(24, 22, 432, 250), DUSK)
				draw_colored_polygon([Vector2(190, 272), Vector2(204, 50), Vector2(276, 50), Vector2(290, 272)], INK)
				draw_rect(Rect2(246, 96, 14, 11), Color("#ffd890"))
			5:
				draw_rect(Rect2(24, 22, 432, 250), INK)
				draw_rect(Rect2(150, 48, 180, 180), Color("#ffd890"))
				draw_line(Vector2(240, 48), Vector2(240, 228), INK, 6)
				_woman(Vector2(290, 226), 0.8)
			6:
				blend(Rect2(24, 22, 432, 180), DUSK)
				draw_circle(Vector2(240, 204), 52, ORANGE)
				draw_rect(Rect2(24, 200, 432, 72), NAVY)
				draw_line(Vector2(60, 200), Vector2(420, 200), CREAM, 5)

	func _woman(foot: Vector2, scale_by: float) -> void:
		draw_colored_polygon([foot + Vector2(-34, 0) * scale_by, foot + Vector2(-12, -96) * scale_by, foot + Vector2(12, -96) * scale_by, foot + Vector2(34, 0) * scale_by], Color("#c9652a"))
		draw_circle(foot + Vector2(0, -116) * scale_by, 20 * scale_by, INK)
		draw_circle(foot + Vector2(0, -112) * scale_by, 14 * scale_by, Color("#e8d0a8"))
		draw_line(foot + Vector2(12, -84) * scale_by, foot + Vector2(46, -122) * scale_by, Color("#c9652a"), 9 * scale_by)
