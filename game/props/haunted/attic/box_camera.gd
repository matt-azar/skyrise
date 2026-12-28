class_name HauntedBoxCamera
extends HauntedAtticProp
## Where the box camera sits. Taken along, it takes real pictures anywhere in
## the house, to print in the darkroom. Now and then there is company in them.

const ID := &"box_camera"

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	_shown = pivot(Vector3.ZERO)
	build(_shown)
	_handle = handle("Take the box camera", Vector3(0.22, 0.24, 0.26), Vector3(0, 0.09, 0), _on_used)


func _on_used(by: Player) -> void:
	if Hands.has(self, ID):
		Hands.of(by).discard()
		_show(true)
		return
	_show(true)
	_show(false)
	Hands.of(by).take(make())
	Captions.say(self, "Eight pictures to a roll. The darkroom prints them.")


func _show(there: bool) -> void:
	_shown.visible = there
	_handle.prompt = "Take the box camera" if there else "Put the box camera back"


static func build(parent: Node3D) -> void:
	Blocks.add_mesh(parent, "Body", Blocks.rounded_mesh(Vector3(0.1, 0.13, 0.16), 0.006, "#17130f r0.75"), Vector3(0, 0.065, 0))
	for x: float in [-0.051, 0.051]:
		Blocks.add_mesh(parent, "Edge", Blocks.box_mesh(Vector3(0.002, 0.118, 0.148), "#2a211a r0.8"), Vector3(x, 0.065, 0))
	var ring := Blocks.add_mesh(parent, "Lens", HauntedShapes.lathe(PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.014, 0.003), Vector2(0.016, 0.01), Vector2(0.024, 0.01), Vector2(0.026, 0)]), Blocks.material("haunted_brass")), Vector3(0, 0.075, -0.08))
	ring.rotation.x = -PI / 2.0
	Blocks.add_mesh(parent, "Finder", Blocks.box_mesh(Vector3(0.026, 0.004, 0.02), "#a8c0c8 r0.05 m0.3"), Vector3(0.026, 0.131, -0.055))
	Blocks.add_mesh(parent, "Key", Blocks.box_mesh(Vector3(0.012, 0.02, 0.006), "haunted_brass"), Vector3(0.058, 0.09, 0.03))
	for x: float in [-0.028, 0.028]:
		Blocks.add_mesh(parent, "Window", Blocks.box_mesh(Vector3(0.022, 0.018, 0.002), "haunted_brass"), Vector3(x, 0.112, -0.0805))
		Blocks.add_mesh(parent, "Pane", Blocks.box_mesh(Vector3(0.016, 0.012, 0.002), "#a8c0c8 r0.05 m0.3"), Vector3(x, 0.112, -0.0815))
	for x: float in [-0.045, 0.045]:
		for y: float in [0.006, 0.124]:
			Blocks.add_mesh(parent, "Corner", Blocks.box_mesh(Vector3(0.012, 0.012, 0.002), "haunted_brass"), Vector3(x, y, -0.0805))
	Blocks.add_mesh(parent, "Plate", Blocks.box_mesh(Vector3(0.034, 0.012, 0.002), "haunted_brass"), Vector3(0, 0.028, -0.0805))
	for z: float in [-0.05, -0.02, 0.01, 0.04]:
		Blocks.add_mesh(parent, "Grain", Blocks.box_mesh(Vector3(0.0015, 0.1, 0.01), "#34261a r0.7"), Vector3(-0.0525, 0.065, z))
	var strap := HauntedShapes.tube(PackedVector3Array([Vector3(0, 0.13, 0.055), Vector3(0, 0.155, 0.03), Vector3(0, 0.155, -0.02), Vector3(0, 0.13, -0.04)]), 0.005, Blocks.material("#3a2416 r0.7"))
	Blocks.add_mesh(parent, "Strap", strap, Vector3.ZERO)


static func make() -> Held:
	var held := Held.new(ID, "Box camera", Vector3(0.12, 0.15, 0.17))
	build(held)
	for mesh: Node in held.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).layers = HauntedFilm.BEHIND_LENS
	held.verb = "Take a picture"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0.06, 0)), Vector3(0.14, -0.3, -0.42))
	held.on_use = func(by: Player) -> void: snap(held, by)
	return held


## Not a method, so the camera works however far from its shelf it is.
static func snap(held: Held, by: Player) -> void:
	if held.data.get("busy", false):
		return
	var room := by.get_tree().get_first_node_in_group(HauntedDarkroom.GROUP) as HauntedDarkroom
	if room == null:
		Captions.say(held, "The film has run out. There is more in the attic studio.")
		return
	if room.film.size() >= HauntedDarkroom.KEEP_FILM:
		Captions.say(held, "The roll is full. Print it in the darkroom.")
		return
	held.data["busy"] = true
	Sounds.play(held, "haunted_attic_box_shutter", Vector3.ZERO, -8.0)
	var eye := by.camera.global_transform
	var house := HauntedHouse.of(room)
	# Somebody extra, about one time in three, and always by the third picture.
	var alone := int(room.memory.get("alone", 0))
	var company: HauntedGhost
	if house != null and (alone >= 2 or randf() < 0.3):
		var known: Array = (HauntedHouse.data().spirits as Dictionary).keys().filter(func(id: String) -> bool: return not house.is_rested(id))
		known.append("stranger")
		company = HauntedFilm.stranger(room, eye, String(known.pick_random()))
	room.memory["alone"] = 0 if company != null else alone + 1
	var place := house.player_place() if house != null else ""
	var shot: Image = await HauntedFilm.take(room, eye)
	var who := ""
	if company != null:
		who = company.who
		company.queue_free()
	room.film.append({"picture": HauntedFilm.pack(shot), "caption": place.capitalize() if not place.is_empty() else "The house", "who": who})
	if is_instance_valid(held):
		held.data["busy"] = false
		Captions.say(held, "%d of %d." % [room.film.size(), HauntedDarkroom.KEEP_FILM])
	room.show_film()
