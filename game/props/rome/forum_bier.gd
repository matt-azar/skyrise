class_name RomeForumBier
extends Prop
## Caesar's bier. After Antony's best speech it burns, and once nobody is looking it is
## gone, as the citizens said it would be. It comes back for the next speech.

const GROUP := &"rome_forum_bier"
const BODY := "res://art/models/rome_bier/rome_bier.glb"

var is_gone := false

var _body: Node3D
var _ash: Node3D
var _fire: Node3D
var _glow: OmniLight3D
var _roar: AudioStreamPlayer3D
var _look: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_body = (load(BODY) as PackedScene).instantiate() as Node3D
	_body.position.y = 0.7
	_body.rotation.y = PI / 2.0
	add_child(_body)
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = Blocks.material("rome_crimson")
	Blocks.light_from_probes(_body)
	_ash = pivot(Vector3(0, 0.706, 0))
	var heap := BowlingAssembly.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	for i: int in 34:
		heap.cylinder(dice.randf_range(0.015, 0.04), dice.randf_range(0.2, 0.7), Vector3(dice.randf_range(-0.95, 0.95), dice.randf_range(0.02, 0.09), dice.randf_range(-0.45, 0.45)), ["#17130f r1", "#241d18 r1", "#3d3731 r1"][i % 3], Vector3(dice.randf_range(-12, 12), dice.randf_range(0, 180), 90), 7)
	heap.ball(Vector3(2.1, 0.12, 1.0), Vector3(0, 0.0, 0), "#4b4742 r1")
	part(heap.build(), Vector3.ZERO, _ash)
	_look = handle("Look at the bier", Vector3(2.3, 0.4, 1.3), Vector3(0, 0.95, 0), func(_player: Player) -> void:
		Captions.say(self, "Ashes. They took the benches from the next street, too." if is_gone else "“But yesterday the word of Caesar might\nHave stood against the world; now lies he there,\nAnd none so poor to do him reverence.”"))
	_show()


func capture() -> bool:
	return is_gone


func restore(state: Variant) -> void:
	is_gone = bool(state)
	_show()


func bring_back() -> void:
	if _fire == null:
		is_gone = false
		_show()


func is_burning() -> bool:
	return _fire != null


func burn() -> void:
	if _fire != null:
		return
	_fire = pivot(Vector3(0, 0.16, 0))
	for i: int in 15:
		var at := Vector3(-1.15 + (i % 8) * 0.33, 0.0, 0.78 if i < 8 else -0.78)
		var flame := RomeFlame.add(_fire, at, 0.55 + fposmod(i * 0.37, 0.45))
		flame.scale = Vector3.ONE * 0.01
		create_tween().tween_property(flame, "scale", Vector3.ONE, 1.4).set_delay(0.5 + absf(i % 8 - 3.5) * 0.25)
	_glow = lamp(Vector3(0, 1.5, 0), Color("ff9448"), 0.0, 8.0)
	create_tween().tween_property(_glow, "light_energy", 1.8, 2.5)
	_roar = loop("loop_rome_fire", Vector3(0, 0.6, 0), 0.0, 24.0)
	_roar.play()
	await get_tree().create_timer(16.0, false).timeout
	var rome := Rome.of(self)
	if rome != null:
		rome.when_unseen(self, Vector3(0, 0.9, 0), _burn_out)
	else:
		_burn_out()


func _burn_out() -> void:
	if _fire == null:
		return
	_fire.queue_free()
	_glow.queue_free()
	_roar.queue_free()
	_fire = null
	is_gone = true
	_show()


func _show() -> void:
	_body.visible = not is_gone
	_ash.visible = is_gone
