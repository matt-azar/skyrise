class_name DeepMatches
extends Prop
## A tin of matches on a wall. Struck with F, one burns for a few seconds. With the
## tin in hand, oil lamps, the stove, the boiler and the pitch pot can be lit.

const ID := &"deep_matches"
const BURNS := 7.0

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	box(Vector3(0.12, 0.16, 0.012), Vector3(0, 0, 0.006), "deep_wood_own")
	box(Vector3(0.1, 0.012, 0.05), Vector3(0, -0.06, 0.03), "deep_wood_own")
	_shown = pivot(Vector3(0, -0.054, 0.032))
	_build(_shown)
	_handle = handle("Take the matches", Vector3(0.2, 0.26, 0.16), Vector3(0, 0, 0.06), _on_used)
	Blocks.light_from_probes(self)


static func held() -> Held:
	var item := Held.new(ID, "Matches", Vector3(0.08, 0.04, 0.06))
	item.verb = "Strike one"
	_build(item)
	item.on_use = _strike.bind(item)
	return item


static func _build(parent: Node3D) -> void:
	var tin := MeshInstance3D.new()
	tin.mesh = Blocks.rounded_mesh(Vector3(0.075, 0.035, 0.05), 0.006, "#7d2a20 r0.4 m0.5")
	tin.position.y = 0.0175
	parent.add_child(tin)
	var label := MeshInstance3D.new()
	label.mesh = Blocks.box_mesh(Vector3(0.05, 0.001, 0.032), "#d9c48c r0.8")
	label.position.y = 0.0353
	parent.add_child(label)


## True if the player can light something. If not, says what is missing.
static func ready(from: Node) -> bool:
	if Hands.has(from, ID):
		Sounds.play(from as Node3D, "deep_match", Vector3.ZERO, -6.0)
		return true
	Captions.say(from, "It needs a match. There are tins of them on the walls.")
	return false


static func _strike(player: Player, item: Held) -> void:
	if item.has_node(^"Match"):
		return
	Sounds.play(player, "deep_match", Vector3.UP * 1.4, -6.0)
	var stick := Node3D.new()
	stick.name = "Match"
	stick.position = Vector3(-0.05, 0.1, -0.05)
	item.add_child(stick)
	var wood := MeshInstance3D.new()
	wood.mesh = Blocks.box_mesh(Vector3(0.003, 0.06, 0.003), "#c9a870 r0.9")
	stick.add_child(wood)
	var flame := MeshInstance3D.new()
	flame.mesh = Shapes.sphere(Vector3(0.012, 0.03, 0.012), Blocks.material("#ffc070 r1 g6"), 10)
	flame.position.y = 0.042
	stick.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = DeepWaters.FLAME
	light.light_energy = 1.6
	light.omni_range = 6.0
	light.position.y = 0.05
	light.light_bake_mode = Light3D.BAKE_DISABLED
	stick.add_child(light)
	var tween := stick.create_tween()
	tween.tween_property(light, ^"light_energy", 1.2, BURNS)
	tween.tween_property(light, ^"light_energy", 0.0, 0.4)
	tween.tween_callback(stick.queue_free)


func _on_used(player: Player) -> void:
	if Hands.has(self, ID):
		Hands.of(player).discard()
		_shown.visible = true
	elif _shown.visible:
		Hands.of(player).take(held())
		_shown.visible = false
	sound("click", Vector3.ZERO, -12.0)
	_handle.prompt = "Take the matches" if _shown.visible else "Put the matches back"


func _physics_process(_delta: float) -> void:
	# Another tin turns up when this one was taken elsewhere.
	if not _shown.visible and Engine.get_physics_frames() % 60 == 0 and not Hands.has(self, ID):
		_shown.visible = true
		_handle.prompt = "Take the matches"
