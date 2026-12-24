class_name MobyShipSails
extends Prop
## Every sail she has. They are rolled up on their yards until the news "sails" says they are
## set, and then each falls open in turn. Pequod.memory["sails"] keeps which.

const MASTS: Array[String] = ["fore", "main", "mizzen"]
const EACH := 1.6 # Seconds for a sail to fall.
const APART := 0.35
const SHUT := 0.03

var is_set := false

var _furled: Array[MeshInstance3D] = []
var _sails: Array[Node3D] = []
var _tween: Tween


func _ready() -> void:
	for mast: String in MASTS:
		_furled.append(part(MobyShipGear.mesh("Furled", "furled_" + mast), Vector3.ZERO))
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://game/props/moby/ship_sail.gdshader")
	cloth.set_shader_parameter(&"cloth", load("res://art/textures/moby_ship/sail.jpg"))
	cloth.set_shader_parameter(&"stitches", load("res://art/textures/moby_ship/sail_normal.jpg"))
	var set_ones := (load("res://art/models/moby_ship/sails.glb") as PackedScene).instantiate() as Node3D
	add_child(set_ones)
	for node: Node in set_ones.get_children():
		var sail := node as MeshInstance3D
		sail.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		for i: int in sail.mesh.get_surface_count():
			if sail.mesh.surface_get_material(i).resource_name == "moby_ship_sail":
				sail.set_surface_override_material(i, cloth)
		sail.visible = false
		_sails.append(sail)
	var ship := Pequod.of(self)
	if ship != null:
		ship.news.connect(_on_news)
		ship.restored.connect(func() -> void: show_now(bool(ship.memory.get("sails", false))))


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"sails":
		change(bool(about.get("set", true)))


## Sets or furls them all at once, such as when the player arrives.
func show_now(now: bool) -> void:
	if _tween != null:
		_tween.kill()
	is_set = now
	for sail: Node3D in _sails:
		sail.visible = now
		sail.scale = Vector3.ONE
	for roll: MeshInstance3D in _furled:
		roll.visible = not now


func change(now: bool) -> void:
	var ship := Pequod.of(self)
	if ship != null:
		ship.memory["sails"] = now
	if now == is_set:
		return
	is_set = now
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	for i: int in _sails.size():
		var sail := _sails[i]
		var wait := i * APART
		if now:
			sail.scale = Vector3(1, SHUT, 1)
			_tween.tween_callback(sail.show).set_delay(wait)
			_tween.tween_property(sail, "scale", Vector3.ONE, EACH).set_delay(wait).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			_tween.tween_property(sail, "scale", Vector3(1, SHUT, 1), EACH).set_delay(wait).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
			_tween.tween_callback(sail.hide).set_delay(wait + EACH)
		if i % 2 == 0:
			_tween.tween_callback(sound.bind("moby_ship_canvas", sail.position, -5.0, randf_range(0.85, 1.1))).set_delay(wait)
	for i: int in _furled.size():
		_tween.tween_callback((func(roll: MeshInstance3D) -> void: roll.visible = not is_set).bind(_furled[i])).set_delay(APART * 3 * i + (0.1 if now else EACH))
