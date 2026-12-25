extends WhiteRoomBathFitting
## Five hats of very different sizes on two shelves.

const HATS: Array[Dictionary] = [
	{"at": Vector3(-0.58, 1.02, 0.2), "size": Vector3(0.07, 0.06, 0.07), "paint": "#4a4f4e", "line": "It is much too small."},
	{"at": Vector3(-0.2, 1.02, 0.2), "size": Vector3(0.3, 0.17, 0.33), "paint": "#8b9a90", "line": "It fits."},
	{"at": Vector3(0.42, 1.02, 0.2), "size": Vector3(0.62, 0.15, 0.3), "paint": "#b39e80", "line": "It has two crowns.", "double": true},
	{"at": Vector3(-0.3, 1.55, 0.22), "size": Vector3(0.62, 0.62, 0.4), "silk": true, "line": "It comes down over your eyes.", "deep": true},
	{"at": Vector3(0.5, 1.55, 0.2), "size": Vector3(0.13, 0.66, 0.13), "silk": true, "line": "It is too narrow to stay on."},
]

var _hats: Array[Node3D] = []
var _busy := false


func _ready() -> void:
	middle = Vector3(0, 1.3, 0.2)
	for i: int in HATS.size():
		var about := HATS[i]
		var size: Vector3 = about.size
		var hat := pivot(about.at)
		var kind := "Silk" if about.has("silk") else "Felt"
		var natural := Vector3(0.334, 0.2 if about.has("silk") else 0.132, 0.384)
		var paint: String = about.get("paint", "#ffffff")
		var mesh := soft("white_room_hats", kind, {"": paint})
		for side: float in ([-1.0, 1.0] if about.has("double") else [0.0]):
			var wide := size.x * (0.5 if about.has("double") else 1.0)
			var crown := part(mesh, Vector3(side * wide * 0.46, 0, 0), hat)
			crown.scale = Vector3(wide, size.y, size.z) / natural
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
