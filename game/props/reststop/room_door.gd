extends Door
## A motel door: turquoise, numbered, and locked unless `room` is empty or the
## key has been here. `glass` makes it a shop door. The leaf, its knob and the
## frame are models, which tools/reststop/models/doors.py makes.

@export var room := ""
@export var glass := false

var unlocked := false


func _ready() -> void:
	super()
	var kind := "room"
	if glass:
		kind = "shop" if width > 0.97 else "glass"
		_dress(_hinge, kind + "_pane")
	_dress(_hinge, kind)
	_dress(self, kind + "_frame")
	for plain: Node in _hinge.find_children("*", "MeshInstance3D", false, false):
		if plain.name.begins_with("Leaf") or plain.name.begins_with("Handle") or (plain as MeshInstance3D).mesh is BoxMesh:
			(plain as MeshInstance3D).hide()
	if not glass and not room.is_empty():
		var plate := Label3D.new()
		plate.text = room
		plate.font = Lettering.font("round")
		plate.font_size = 64
		plate.pixel_size = 0.11 / 64.0
		plate.outline_size = 0
		plate.modulate = Color(0.05, 0.22, 0.22)
		plate.shaded = true
		plate.position = Vector3(width / 2.0, 1.62, 0.0292)
		plate.double_sided = false
		_hinge.add_child(plate)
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


func _dress(parent: Node3D, part: String) -> void:
	var shown := Blocks.add_mesh(parent, part.to_pascal_case(), RestStopParts.mesh("doors", part), Vector3.ZERO)
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
