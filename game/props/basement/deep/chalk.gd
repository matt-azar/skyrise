class_name DeepChalk
extends Prop
## A box of chalk, and every mark made with it. F marks the wall or floor in front:
## arrows point the way the player faces along the wall. Marks stay. After a while
## there is one that nobody here made.

const ID := &"deep_chalk"
const SIGNS: Array[String] = ["→", "←", "↑", "×", "○"]
const NAMES: Array[String] = ["an arrow right", "an arrow left", "an arrow up", "a cross", "a ring"]
const LIMIT := 60
## Where the stranger's mark goes: on the wall of the long low passage.
const STRANGER := {"at": [-35.56, -2.55, 16.2], "face": [-1, 0, 0], "sign": 0}

var marks: Array = []
var _next := 0


func _ready() -> void:
	remember()
	box(Vector3(0.2, 0.05, 0.12), Vector3(0, 0.025, 0), "deep_wood_own")
	for i: int in 6:
		cylinder(0.009, 0.09, Vector3(-0.07 + i * 0.028, 0.055, 0), "#eceae0 r0.95").rotation.x = PI / 2.0
	handle("Take some chalk", Vector3(0.28, 0.16, 0.2), Vector3(0, 0.05, 0), _on_used)


func _on_used(player: Player) -> void:
	if Hands.has(self, ID):
		Hands.of(player).discard()
		return
	var item := Held.new(ID, "Chalk", Vector3(0.05, 0.02, 0.1))
	item.verb = "Mark the wall"
	var stick := MeshInstance3D.new()
	stick.mesh = Blocks.cylinder_mesh(Vector3(0.018, 0.09, 0.018), "#eceae0 r0.95")
	stick.rotation.x = -1.1
	stick.position.y = 0.05
	item.add_child(stick)
	item.on_use = mark
	Hands.of(player).take(item)
	sound("deep_tap", Vector3.ZERO, -16.0, 1.4)


## Draws the next sign where the player looks.
func mark(player: Player) -> void:
	var eye := player.camera.global_position
	var ahead := -player.camera.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(eye, eye + ahead * 2.4, 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		Captions.say(self, "Nothing here to write on.")
		return
	var at := to_local(hit.position + hit.normal * 0.012)
	var face: Vector3 = hit.normal
	marks.append({"at": [at.x, at.y, at.z], "face": [face.x, face.y, face.z], "sign": _next, "turn": player.yaw})
	while marks.size() > LIMIT:
		marks.pop_front()
	sound("deep_chalk", at, -8.0, randf_range(0.9, 1.1))
	_next = (_next + 1) % SIGNS.size()
	Hands.of(player).item.verb = "Draw " + NAMES[_next]
	Hands.of(player).describe()
	if marks.size() == 4:
		var stranger := STRANGER.duplicate(true)
		var spot := to_local(DeepWaters.of(self).to_global(Vector3(stranger.at[0], stranger.at[1], stranger.at[2])))
		stranger.at = [spot.x, spot.y, spot.z]
		stranger["stranger"] = true
		marks.append(stranger)
	DeepWaters.of(self).note("chalk", marks.size())
	_draw()


func _draw() -> void:
	for old: Node in find_children("Mark*", "Label3D", false, false):
		old.free()
	for i: int in marks.size():
		var one: Dictionary = marks[i]
		var face := Vector3(one.face[0], one.face[1], one.face[2])
		var label := words(SIGNS[int(one.sign)], 0.42, Vector3(one.at[0], one.at[1], one.at[2]), Color(0.93, 0.92, 0.86, 0.85), "hand")
		label.name = "Mark%d" % i
		if absf(face.y) > 0.8:
			label.basis = Basis(Vector3.UP, float(one.get("turn", 0.0))) * Basis(Vector3.RIGHT, -PI / 2.0 * signf(face.y))
		else:
			label.basis = Basis.looking_at(-face, Vector3.UP)
		label.double_sided = false
		label.shaded = false
		label.modulate = Color(0.62, 0.6, 0.54, 0.85)
		label.visibility_range_end = 26.0


func capture() -> Dictionary:
	return {"marks": marks.duplicate(true), "next": _next}


func restore(state: Dictionary) -> void:
	marks = (state.marks as Array).duplicate(true)
	_next = int(state.next)
	_draw()
