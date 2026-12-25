class_name YellowProp
extends Prop
## Base for the props of the thirteenth floor.


static var _shapes: Dictionary[String, Mesh] = {}


## A part of one of this floor's models, such as "furniture/chair". See tools/yellow/models/.
static func shape(id: String) -> Mesh:
	if not _shapes.has(id):
		var file := id.get_slice("/", 0)
		var whole := (load("res://art/models/yellow_%s/%s.glb" % [file, file]) as PackedScene).instantiate()
		for node: Node in whole.find_children("*", "MeshInstance3D", true, false):
			_shapes["%s/%s" % [file, node.name]] = (node as MeshInstance3D).mesh
		whole.free()
	return _shapes[id]


func piece(id: String, at := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	return part(shape(id), at, parent)


func yellow() -> Yellow:
	return Yellow.of(self)


## Whether nobody could see a point, given from the prop's origin.
func is_unseen(at: Vector3) -> bool:
	var whole := yellow()
	return whole != null and not whole.is_seen(to_global(at))


func player_distance() -> float:
	var whole := yellow()
	var walker := whole.player() if whole != null else null
	return walker.global_position.distance_to(global_position) if walker != null else INF


## Calls `action` every few seconds.
func every(seconds: float, action: Callable) -> Timer:
	var timer := Timer.new()
	timer.wait_time = seconds
	timer.autostart = true
	timer.timeout.connect(action)
	add_child(timer)
	return timer


## A thin sheet of lettering that this floor's light falls on.
func label(text: String, height: float, at: Vector3, color := Color("2a2418"), font := "sign", parent: Node3D = self) -> Label3D:
	var made := words(text, height, at, color, font, parent)
	made.shaded = false
	return made


func held(id: StringName, title: String, size: Vector3, verb := "", on_use := Callable()) -> Held:
	var made := Held.new(id, title, size)
	made.verb = verb
	made.on_use = on_use
	return made


## Gives something to the player, painted for this floor.
func give(to: Player, item: Held) -> void:
	YellowLook.convert_all(item)
	Hands.of(to).take(item)
	yellow().light.tell_materials()
