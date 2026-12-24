extends WhiteRoomBathFitting
## Five hats on two shelves, for heads that somebody guessed at.

const HATS: Array[Dictionary] = [
	{"at": Vector3(-0.58, 1.02, 0.2), "size": Vector3(0.07, 0.06, 0.07), "paint": "#2e3130 r0.6", "line": "It would suit a thumb."},
	{"at": Vector3(-0.2, 1.02, 0.2), "size": Vector3(0.3, 0.17, 0.33), "paint": "#6d7a72 r0.85", "line": "It fits. This is the only one they measured."},
	{"at": Vector3(0.42, 1.02, 0.2), "size": Vector3(0.62, 0.15, 0.3), "paint": "#8c7a62 r0.85", "line": "Two crowns, one brim. For someone who was seen from two sides.", "double": true},
	{"at": Vector3(-0.3, 1.55, 0.22), "size": Vector3(0.62, 0.62, 0.4), "paint": "#22262a r0.4", "line": "It is dark in here, and larger than it looked.", "deep": true},
	{"at": Vector3(0.5, 1.55, 0.2), "size": Vector3(0.13, 0.66, 0.13), "paint": "#22262a r0.4", "line": "It balances on the very top."},
]

var _hats: Array[Node3D] = []
var _busy := false


func _ready() -> void:
	middle = Vector3(0, 1.3, 0.2)
	for i: int in HATS.size():
		var about := HATS[i]
		var size: Vector3 = about.size
		var hat := pivot(about.at)
		var half := size.x / 4.0 if about.has("double") else size.x / 2.0
		var crown := PackedVector2Array([Vector2(1.0, 0.03), Vector2(1.0, 0.0), Vector2(0.62, 0.015), Vector2(0.6, 0.1), Vector2(0.6, 0.8), Vector2(0.54, 0.95), Vector2(0.4, 1.0), Vector2(0.0, 0.98)])
		for side: float in ([-1.0, 1.0] if about.has("double") else [0.0]):
			var outline := PackedVector2Array()
			for point: Vector2 in crown:
				outline.append(Vector2(point.x * half, point.y * size.y))
			part(Shapes.lathe(outline, PenthouseRoom.cloth(about.paint), 28, Vector2(1, size.z / 2.0 / half)), Vector3(side * half * 0.92, 0, 0), hat)
			part(Shapes.lathe(PackedVector2Array([Vector2(0.612 * half, 0.05 * size.y), Vector2(0.612 * half, 0.24 * size.y)]), Blocks.material("#b8b39c r0.7"), 28, Vector2(1, size.z / 2.0 / half)), Vector3(side * half * 0.92, 0, 0), hat)
		merge_parts(hat)
		_hats.append(hat)
		handle("Try on this hat", (size + Vector3(0.04, 0.05, 0)).max(Vector3.ONE * 0.12), (about.at as Vector3) + Vector3(0, size.y / 2.0, 0), _try_on.bind(i))
	live()


## Up out of sight, a moment on the head, and back on its shelf.
func _try_on(player: Player, i: int) -> void:
	if _busy:
		return
	_busy = true
	var hat := _hats[i]
	var home := hat.position
	var above := to_local(player.camera.global_position) + Vector3.UP * 0.5
	sound(S + "robe", home, -10.0, 1.4)
	var lift := create_tween().set_trans(Tween.TRANS_SINE)
	lift.tween_property(hat, "position", above, 0.5)
	await lift.finished
	Captions.say(self, String(HATS[i].line))
	hat.hide()
	var dark := _brim(1.0 if HATS[i].has("deep") else 0.16)
	await get_tree().create_timer(2.4, false).timeout
	dark.queue_free()
	hat.show()
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(hat, "position", home, 0.5)
	await back.finished
	_busy = false


## The edge of the hat, coming down from the top of the view.
func _brim(share: float) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 0 # Under the captions.
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.03, 0.035, 0.98)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.anchor_right = 1.0
	shade.anchor_bottom = 0.0
	layer.add_child(shade)
	add_child(layer)
	create_tween().set_trans(Tween.TRANS_QUAD).tween_property(shade, "anchor_bottom", share, 0.25)
	return layer
