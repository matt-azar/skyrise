extends Prop
## The hot towel warmer: open it, take a towel, and press it to your face.

var _is_open := false
var _hinge: Node3D
var _door: Interactable
var _towels: Interactable
var _rolls: Array[MeshInstance3D] = []


func _ready() -> void:
	for i: int in 6:
		var roll := cylinder(0.042, 0.3, Vector3(0, 0.1 + (i / 3) * 0.135, -0.09 + (i % 3) * 0.09), "hotel_linen")
		roll.rotation.z = PI / 2.0
		_rolls.append(roll)
	_hinge = pivot(Vector3(-0.21, 0.2, 0.16))
	rounded(Vector3(0.42, 0.34, 0.022), 0.008, Vector3(0.21, 0, 0), "chrome", _hinge)
	cylinder(0.11, 0.024, Vector3(0.21, 0, 0.001), "#2a1a12 r0.05 g0.15", _hinge).rotation.x = PI / 2.0
	rounded(Vector3(0.02, 0.16, 0.03), 0.008, Vector3(0.38, 0, 0.026), "hotel_gold", _hinge)
	_door = handle("Open the towel warmer", Vector3(0.42, 0.34, 0.05), Vector3(0.21, 0, 0.01), func(_player: Player) -> void: _swing(), _hinge)
	_towels = handle("Take a hot towel", Vector3(0.32, 0.28, 0.12), Vector3(0, 0.18, 0.08), _take)
	_towels.collision_layer = 0


func _swing() -> void:
	_is_open = not _is_open
	_door.prompt = "Close the towel warmer" if _is_open else "Open the towel warmer"
	_towels.collision_layer = Interactable.LAYER if _is_open else 0
	sound("hotel_lib_steam" if _is_open else "door_close", Vector3(0, 0.2, 0.1), -10.0, 1.0 if _is_open else 1.6)
	create_tween().tween_property(_hinge, "rotation:y", -1.9 if _is_open else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	if _is_open:
		var mirror := get_tree().get_first_node_in_group(HotelBarberMirror.GROUP) as HotelBarberMirror
		if mirror != null:
			mirror.steam(0.35)


func _take(player: Player) -> void:
	for roll: MeshInstance3D in _rolls:
		if roll.visible:
			roll.hide()
			break
	if _rolls.all(func(roll: MeshInstance3D) -> bool: return not roll.visible):
		for roll: MeshInstance3D in _rolls: # Never the last one.
			roll.show()
	var towel := Held.new(&"hot_towel", "Hot towel", Vector3(0.24, 0.05, 0.1))
	var cloth := Blocks.add_mesh(towel, "Cloth", Blocks.rounded_mesh(Vector3(0.24, 0.07, 0.09), 0.03, "hotel_linen"), Vector3(0, 0.035, 0))
	cloth.name = "Cloth"
	towel.verb = "Press it to your face"
	towel.on_use = _press
	Hands.of(player).take(towel)


func _press(player: Player) -> void:
	var hands := Hands.of(player)
	var towel := hands.item
	towel.on_use = Callable()
	Sounds.play(towel, "hotel_lib_steam", Vector3.ZERO, -12.0, 0.7)
	var layer := CanvasLayer.new()
	var white := ColorRect.new()
	white.color = Color(0.86, 0.82, 0.76, 0.0)
	white.set_anchors_preset(Control.PRESET_FULL_RECT)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(white)
	layer.layer = -1
	add_child(layer)
	var tween := create_tween()
	tween.tween_property(towel, "pose:origin", Vector3(0, -0.05, -0.16), 0.5).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(white, "color:a", 1.0, 0.7)
	tween.tween_callback(func() -> void: Captions.say(self, "Warm, dark, and a little lemon. For a while nobody needs you."))
	tween.tween_interval(2.6)
	tween.tween_property(white, "color:a", 0.0, 1.2)
	tween.parallel().tween_property(towel, "pose:origin", Vector3(0.2, -0.3, -0.5), 0.8)
	tween.tween_callback(func() -> void:
		layer.queue_free()
		if is_instance_valid(towel):
			towel.title = "Cold towel"
			towel.verb = ""
			hands.describe())
