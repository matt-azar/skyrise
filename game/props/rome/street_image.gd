class_name RomeStreetImage
extends Prop
## One of Caesar's images, decked with ceremonies: a laurel and a crimson scarf. Flavius
## wants them off. The images don't stay bare for long, and when all of them have been
## undressed the tribunes who asked for it are heard no more.

const GROUP := &"rome_street_images"
## Casca's words, in the play's next scene.
const NEWS := "“Marullus and Flavius, for pulling scarfs off Caesar’s images, are put to silence.”"
const TOP := 1.05

var dressed := true

var _trophies: Node3D
var _on_floor: Node3D
var _handle: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_trophies = pivot(Vector3(0, TOP, 0))
	var paint := Blocks.material("rome_crimson")
	var over: Array[Vector3] = [Vector3(-0.2, 0.0, 0.17), Vector3(-0.2, 0.12, 0.175), Vector3(-0.17, 0.25, 0.15), Vector3(-0.1, 0.34, 0.08), Vector3(0.0, 0.3, 0.19), Vector3(0.1, 0.2, 0.215), Vector3(0.2, 0.08, 0.19), Vector3(0.23, -0.1, 0.24), Vector3(0.23, -0.4, 0.25)]
	_trophies.add_child(RomeStreet.cloth(over, Vector3(0.25, 0.1, 0.96).normalized(), 0.13, paint, 0.008, 2.0))
	var down: Array[Vector3] = [Vector3(-0.1, 0.33, 0.1), Vector3(0.02, 0.22, 0.2), Vector3(0.12, 0.1, 0.225), Vector3(0.2, -0.02, 0.24), Vector3(0.22, -0.2, 0.245), Vector3(0.22, -0.45, 0.245)]
	_trophies.add_child(RomeStreet.cloth(down, Vector3(0.6, 0.8, 0), 0.15, paint, 0.014, 2.5, 0.3))
	_trophies.add_child(_laurel(0.108, Vector3(0, 0.51, 0.01), Vector3(0.2, 0, 0)))
	_on_floor = pivot(Vector3(0.36, 0.012, 0.42))
	var heap: Array[Vector3] = [Vector3(-0.22, 0.0, 0), Vector3(-0.1, 0.03, 0.05), Vector3(0, 0.012, 0), Vector3(0.1, 0.035, -0.06), Vector3(0.24, 0.0, 0.02)]
	_on_floor.add_child(RomeStreet.cloth(heap, Vector3(0, 0, 1), 0.22, paint, 0.012, 2.0))
	_on_floor.add_child(_laurel(0.108, Vector3(0.02, 0.045, 0.02), Vector3(0.12, 0, 0.05)))
	_handle = handle("", Vector3(0.6, 0.85, 0.55), Vector3(0, TOP + 0.3, 0.05), func(_player: Player) -> void: dress(not dressed))
	_show()


func _laurel(wide: float, at: Vector3, turn: Vector3) -> MeshInstance3D:
	var made := BowlingAssembly.new()
	for i: int in 26:
		var way := 0.25 + (TAU - 0.5) * i / 25.0
		var out := wide * (1.0 + 0.05 * (i % 2))
		made.ball(Vector3(0.06, 0.008, 0.021), Vector3(sin(way) * out, 0.007 * (i % 3), cos(way) * out), ["#55713a r0.5", "#718a45 r0.5", "#8d8a45 r0.5"][i % 3], Vector3(0, rad_to_deg(way) + (24.0 if i % 2 == 0 else -24.0), 14), 8)
	var node := part(made.build(), at)
	remove_child(node)
	node.rotation = turn
	return node


func dress(now: bool) -> void:
	dressed = now
	_show()
	sound("rome_street_cloth", Vector3(0, TOP + 0.3, 0.2), -7.0, 1.0 if now else 1.15)
	var rome := Rome.of(self)
	var all := get_tree().get_nodes_in_group(GROUP)
	if now:
		if rome != null:
			rome.memory.erase("street_silenced")
		Captions.say(self, "Decked again. The laurel sits a little to one side.")
		return
	if all.all(func(one: Node) -> bool: return not (one as RomeStreetImage).dressed):
		if rome != null:
			rome.memory["street_silenced"] = true
			rome.tell(&"tribunes_silenced")
		Captions.say(self, NEWS, 6.0)
		_dress_again()
	else:
		Captions.say(self, "“Disrobe the images, if you do find them deck’d with ceremonies.” That’s one.")


## By the time anyone looks again, somebody has put it back.
func _dress_again() -> void:
	await get_tree().create_timer(150.0, false).timeout
	var rome := Rome.of(self)
	if rome == null:
		return
	for one: Node in get_tree().get_nodes_in_group(GROUP):
		var image := one as RomeStreetImage
		await rome.when_unseen(image, Vector3(0, TOP, 0), func() -> void:
			image.dressed = true
			image._show())
	rome.memory.erase("street_silenced")


func _show() -> void:
	_trophies.visible = dressed
	_on_floor.visible = not dressed
	_handle.prompt = "Pull off the scarf" if dressed else "Put the scarf back"


func capture() -> Variant:
	return dressed


func restore(state: Variant) -> void:
	dressed = bool(state)
	_show()
