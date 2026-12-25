class_name B16Thorn
extends Prop
## "Then stretched I forth my hand a little forward, and plucked a branchlet off from a great thorn."
## The twig breaks, the tree bleeds from it and says what it says in the poem.

const BLEED := preload("res://game/props/finale/inferno/b16_bleed.gdshader")

var is_broken := false

var _twig: Node3D
var _blood: ShaderMaterial
var _drops: ShaderMaterial
var _break: Interactable


func _ready() -> void:
	remember()
	var at: Array = B16Plan.data().twig
	var root := Vector3(at[0], at[1], at[2])
	var way := (Vector3(at[3], at[4], at[5]) - root).normalized()
	var bark := B16Scene.of(self).stone("tree")
	_twig = pivot(root)
	_twig.basis = Basis.looking_at(-(way + Vector3(-0.9, -0.25, 0.1)).normalized())
	part(B16Plan.model("twig"), Vector3.ZERO, _twig).material_override = bark
	_blood = _wet(Vector2(0.075, 0.9), root + Vector3(-0.05, -0.36, 0.03), 0.0)
	_drops = _wet(Vector2(0.06, 1.5), root + Vector3(-0.1, -0.78, 0.02), 1.0)
	_break = handle("Break off a twig", Vector3(0.5, 0.5, 0.5), root + _twig.basis.z * 0.25, func(_player: Player) -> void: _snap())
	_bleed(0.0)


func capture() -> Dictionary:
	return {"broken": is_broken}


func restore(state: Dictionary) -> void:
	is_broken = state.get("broken", false)
	if is_broken:
		_twig.visible = false
		_break.enabled = false
		_break.collision_layer = 0
		_bleed(0.35)


func _snap() -> void:
	is_broken = true
	_break.enabled = false
	_break.collision_layer = 0
	sound("museum_twig", _twig.position, 2.0)
	var fall := create_tween().set_parallel()
	fall.tween_property(_twig, "position", _twig.position + Vector3(-0.25, -1.45, 0.1), 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_twig, "rotation", _twig.rotation + Vector3(0.9, 0.7, 1.3), 0.62)
	create_tween().tween_method(_bleed, 0.0, 1.0, 2.2)
	await get_tree().create_timer(1.0).timeout
	if not is_inside_tree():
		return
	sound("b16_sigh", _break.position, 0.0)
	var words := FinalePoem.lines("inferno", 13)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	# "Why dost thou mangle me?" and "Why dost thou rend me?"
	for said: String in [String(words[32]).get_slice("“", 1), String(words[34]).get_slice("“", 1), String(words[36])]:
		player.hint_changed.emit("“" + said.trim_suffix("”").trim_suffix(";") + "”")
		await get_tree().create_timer(4.0).timeout
		if not is_inside_tree():
			return
	player.hint_changed.emit("")
	create_tween().tween_method(_bleed, 1.0, 0.35, 20.0)


func _bleed(much: float) -> void:
	_blood.set_shader_parameter(&"much", much)
	_drops.set_shader_parameter(&"much", much)


func _wet(size: Vector2, at: Vector3, drops: float) -> ShaderMaterial:
	var quad := QuadMesh.new()
	quad.size = size
	var material := ShaderMaterial.new()
	material.shader = BLEED
	material.set_shader_parameter(&"drops", drops)
	part(quad, at).material_override = material
	return material
