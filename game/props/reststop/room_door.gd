extends Door
## A motel door: turquoise, numbered, and locked unless `room` is empty or the
## key has been here. `glass` makes it a shop door.

@export var room := ""
@export var glass := false
@export var paint := "reststop_turquoise"

var unlocked := false


func _ready() -> void:
	super()
	var leaf := _hinge.get_node(^"Leaf") as MeshInstance3D
	var size := (leaf.mesh as BoxMesh).size
	if glass:
		leaf.hide()
		var middle := leaf.position
		for x: float in [-1.0, 1.0]:
			_bit(Vector3(0.07, size.y, 0.045), middle + Vector3(x * (size.x / 2.0 - 0.035), 0, 0), "#b8c2c4 r0.3 m0.8")
		for y: float in [-1.0, 1.0]:
			_bit(Vector3(size.x, 0.1, 0.045), middle + Vector3(0, y * (size.y / 2.0 - 0.05), 0), "#b8c2c4 r0.3 m0.8")
		_bit(Vector3(size.x, 0.05, 0.05), middle + Vector3(0, -0.05, 0), "#b8c2c4 r0.3 m0.8")
		_bit(Vector3(size.x - 0.14, size.y - 0.2, 0.012), middle, "glass")
	else:
		leaf.mesh = Blocks.box_mesh(size, paint)
		if not room.is_empty():
			var plate := Label3D.new()
			plate.text = room
			plate.font = Lettering.font("round")
			plate.font_size = 64
			plate.pixel_size = 0.13 / 64.0
			plate.outline_size = 0
			plate.modulate = Color(0.85, 0.88, 0.86)
			plate.shaded = true
			plate.position = Vector3(width / 2.0, 1.62, THICKNESS / 2.0 + 0.004)
			plate.double_sided = false
			_hinge.add_child(plate)
			var bolt := _bit(Vector3(0.05, 0.05, 0.02), Vector3(width - 0.1, 1.17, THICKNESS / 2.0 + 0.01), "chrome")
			bolt.name = "Lock"
	Blocks.light_from_probes(_hinge)
	RestStop.of(self).changed.connect(func(key: StringName) -> void:
		if key == &"quarters":
			return
		_show())


func capture() -> Variant:
	return [unlocked, super()]


func restore(state: Variant) -> void:
	unlocked = bool((state as Array)[0])
	super((state as Array)[1])


## Always inward, so an open door never blocks the balcony.
func open(_from: Variant = null, instant := false) -> void:
	_swing(true, OPEN_ANGLE, instant)


func is_locked() -> bool:
	return not room.is_empty() and not unlocked


func _on_used(player: Player) -> void:
	if is_locked() and to_local(player.global_position).z > 0.0:
		if not Hands.has(self, "reststop_key:" + room):
			Sounds.play(self, "reststop_locked", Vector3(0.3, 1.0, 0), -6.0)
			Captions.say(self, "Locked. The office has the keys.")
			return
		unlocked = true
		Sounds.play(self, "reststop_key", Vector3(0.3, 1.1, 0), -6.0)
		Facts.announce(&"device_used", "reststop_room_" + room)
	super(player)


func _show() -> void:
	super()
	if _handle != null and is_locked():
		_handle.prompt = "Room " + room


func _bit(size: Vector3, at: Vector3, material: String) -> MeshInstance3D:
	return Blocks.add_mesh(_hinge, "Bit", Blocks.box_mesh(size, material), at)
