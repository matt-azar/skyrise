class_name HauntedBishop
extends Prop
## Bishop, who drew the hearse and stayed with it. He is heard now and then, and
## the spirit lantern shows him. He takes an apple from anyone, seen or not.
##
## The origin is on the floor under his middle, and he faces +Z.

const HEAD := "res://art/models/horse_head/horse_head.gltf"
const MOUTH := Vector3(0, 1.62, 1.35)
const APPLE := "trade_apple"

var veil: HauntedVeil

var _head: Node3D
var _tail: Node3D
var _offer: Interactable
var _until := 14.0
var _clock := 0.0
var _busy := false


func _ready() -> void:
	var pale := ShaderMaterial.new()
	pale.shader = load("res://game/props/haunted/trade/pale.gdshader") as Shader
	pale.set_shader_parameter(&"presence", 0.75)
	var body := pivot(Vector3.ZERO)
	# A barrel, a chest and a rump, spun lengthwise as one.
	var barrel := HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.16, 0.03), Vector2(0.27, 0.12), Vector2(0.32, 0.28), Vector2(0.31, 0.48), Vector2(0.29, 0.7), Vector2(0.3, 0.95), Vector2(0.31, 1.15), Vector2(0.27, 1.34), Vector2(0.17, 1.48), Vector2(0, 1.54)]), pale, 24, Vector2(0.92, 1.12))
	var laid := _plain(barrel, Vector3(0, 1.22, -0.78), body)
	laid.rotation.x = PI / 2.0
	for way: float in [-1.0, 1.0]:
		var hind := way < 0.0
		for side: float in [-1.0, 1.0]:
			var x := side * 0.17
			var path := PackedVector3Array([Vector3(x, 1.15, -0.5), Vector3(x, 0.78, -0.48), Vector3(x, 0.55, -0.66), Vector3(x, 0.16, -0.62), Vector3(x, 0.06, -0.57)]) if hind \
					else PackedVector3Array([Vector3(x, 1.1, 0.5), Vector3(x, 0.8, 0.5), Vector3(x, 0.55, 0.52), Vector3(x, 0.16, 0.51), Vector3(x, 0.06, 0.56)])
			_plain(HauntedShapes.tube(path, 0.05, pale), Vector3.ZERO, body)
			_plain(HauntedShapes.sphere(Vector3(0.2, 0.52, 0.27) if hind else Vector3(0.17, 0.42, 0.2), pale, 14), Vector3(x, 0.98, path[0].z), body)
			_plain(HauntedShapes.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.055, 0.09), Vector2(0, 0.09)]), pale, 12), Vector3(x, 0, path[4].z + 0.02), body)
	_head = pivot(Vector3(0, 1.36, 0.5), body)
	var bust := (load(HEAD) as PackedScene).instantiate() as Node3D
	for mesh: Node in bust.find_children("*", "MeshInstance3D", true, false):
		var made := _plain((mesh as MeshInstance3D).mesh, Vector3(0, 0, 0), _head)
		made.scale = Vector3.ONE * 2.3
		made.rotation.x = 0.25
	bust.free()
	for i: int in 5: # His plume.
		var lean := (i - 2) * 0.07
		_plain(HauntedShapes.tube(PackedVector3Array([Vector3(0, 0.8, 0.1), Vector3(lean * 0.4, 0.98, 0.1), Vector3(lean, 1.1, 0.06), Vector3(lean * 1.7, 1.12, -0.04), Vector3(lean * 2.0, 1.04, -0.12)]), 0.022, pale), Vector3.ZERO, _head)
	var neck := _plain(HauntedShapes.sphere(Vector3(0.36, 0.8, 0.5), pale, 18), Vector3(0, 1.42, 0.52), body)
	neck.rotation.x = 0.5
	_tail = pivot(Vector3(0, 1.36, -0.76), body)
	_plain(HauntedShapes.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.05, -0.1), Vector3(0, -0.35, -0.17), Vector3(0, -0.8, -0.13)]), 0.055, pale), Vector3.ZERO, _tail)
	handle("Pat him", Vector3(0.7, 1.0, 1.9), Vector3(0, 1.3, 0.1), _pat, body)
	veil = HauntedVeil.over(body)
	_offer = handle("Hold out the apple", Vector3(0.7, 0.7, 0.8), MOUTH, _feed)
	_offer.collision_layer = 0
	var house := HauntedHouse.of(self)
	if house != null:
		house.news.connect(_on_news)


func _plain(mesh: Mesh, at: Vector3, parent: Node3D) -> MeshInstance3D:
	var node := part(mesh, at, parent)
	var pale := mesh.surface_get_material(0)
	if not pale is ShaderMaterial:
		var ghostly := ShaderMaterial.new()
		ghostly.shader = load("res://game/props/haunted/trade/pale.gdshader") as Shader
		ghostly.set_shader_parameter(&"presence", 0.75)
		node.material_override = ghostly
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end = 0.0
	return node


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.distance(global_position) > 9.0:
		return
	_offer.collision_layer = Interactable.LAYER if Hands.has(self, APPLE) else 0
	_clock += delta
	_head.rotation.x = sin(_clock * 0.7) * 0.05 + sin(_clock * 0.31) * 0.05
	_tail.rotation.z = sin(_clock * 1.7) * 0.12
	_until -= delta
	if _until <= 0.0:
		_until = randf_range(22.0, 50.0)
		sound(["haunted_trade_snort", "haunted_trade_hoof", "haunted_trade_whicker"].pick_random(), Vector3(0, 1.2, 0.8), -12.0, randf_range(0.92, 1.05))


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"hearse":
		veil.forced = about.driving
	elif what == &"harness_bells":
		await get_tree().create_timer(1.0).timeout
		sound("haunted_trade_whicker", MOUTH, -6.0)


func _pat(_by: Player) -> void:
	sound("haunted_trade_snort", MOUTH, -10.0, 0.9)
	Captions.say(self, "Cold, and very soft. He leans into it.")
	create_tween().tween_property(_head, ^"rotation:x", 0.3, 0.6).set_trans(Tween.TRANS_SINE)


func _feed(by: Player) -> void:
	if _busy or not Hands.has(self, APPLE):
		return
	_busy = true
	Hands.of(by).discard()
	sound("crunch", MOUTH, -4.0, 0.7)
	Captions.say(self, "Something takes it, very gently.")
	await get_tree().create_timer(1.1).timeout
	sound("crunch", MOUTH, -6.0, 0.62)
	await get_tree().create_timer(1.4).timeout
	sound("haunted_trade_whicker", MOUTH, -4.0)
	var house := HauntedHouse.of(self)
	if house != null:
		house.memory["bishop_fed"] = int(house.memory.get("bishop_fed", 0)) + 1
		house.tell(&"bishop_fed")
	_busy = false
