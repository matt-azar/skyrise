class_name D89Doves
extends Prop
## White doves on a copper tree of myrtle, the birds and the tree of Venus. They turn toward whoever
## comes near. One that is touched flies once round and comes back to its twig.

const PERCHES: Array[Vector3] = [Vector3(0.485, 1.202, 0.15), Vector3(0.153, 1.434, 0.674), Vector3(-0.285, 1.668, 0.266), Vector3(-0.726, 1.327, -0.224), Vector3(-0.102, 1.55, -0.451), Vector3(0.58, 1.21, -0.538)] ## As tools/finale/land/d89.py prints them.
const SPREAD := Vector3(1.4, 1.05, 1.4)
const NEAR := 11.0
const PAINT := preload("res://game/props/finale/paradiso/d89_dove.gdshader")
const COATS: Array[Array] = [["#fff3ea", "#c8564a"], ["#ffdccb", "#a83a44"], ["#f6e6ee", "#8f5a86"]] ## Their colors, and those of the bars on wings and tail.
const WHOLE := 4.0 ## Feathers and leaves are thin, and simpler shapes for afar would show too soon.
const LIFTED := 2 ## This one holds its wings up.

var birds: Array[Node3D] = []

var _wings: Array[Array] = []
var _shut: Array[Node3D] = [] # The wings laid against the flanks.
var _away: Array[bool] = []
var _wait: Array[float] = []


func _ready() -> void:
	var hall := D89Hall.of(self)
	var tree := part(D89Hall.mesh("d89_things", "branch"), Vector3.ZERO)
	tree.material_override = hall.metal()
	tree.scale = SPREAD
	tree.lod_bias = WHOLE
	var paints: Array[ShaderMaterial] = []
	for coat: Array in COATS:
		var paint := ShaderMaterial.new()
		paint.shader = PAINT
		paint.set_shader_parameter(&"stone", Color(coat[0] as String))
		paint.set_shader_parameter(&"second", Color(coat[1] as String))
		paints.append(hall.hear(paint))
	var fine := hall.metal(Color("#c9583c"))
	var body := D89Hall.mesh("d89_dove", "body")
	var small := D89Hall.mesh("d89_dove", "small")
	var shut := D89Hall.mesh("d89_dove", "shut")
	var wing := D89Hall.mesh("d89_dove", "wing")
	for i: int in PERCHES.size():
		var bird := pivot(PERCHES[i] * SPREAD + Vector3.UP * 0.02)
		bird.rotation.y = i * 2.1
		bird.scale = Vector3.ONE * 1.2
		var plumage := part(body, Vector3.ZERO, bird)
		plumage.material_override = paints[i % 3]
		part(small, Vector3.ZERO, bird).material_override = fine
		var folded := part(shut, Vector3.ZERO, bird)
		folded.material_override = paints[i % 3]
		_shut.append(folded)
		for piece: GeometryInstance3D in [folded, plumage]:
			piece.lod_bias = WHOLE
		var pair: Array[Node3D] = []
		for side: float in [1.0, -1.0]:
			var shoulder := pivot(Vector3(side * 0.036, 0.138, 0.042), bird)
			var feathers := part(wing, Vector3.ZERO, shoulder)
			feathers.material_override = paints[i % 3]
			if side < 0.0:
				feathers.scale.x = -1.0
			feathers.lod_bias = WHOLE
			pair.append(shoulder)
		_wings.append(pair)
		_rest(i)
		birds.append(bird)
		_away.append(false)
		_wait.append(0.2 + i * 0.3)
		handle("Touch", Vector3(0.3, 0.34, 0.36), Vector3(0, 0.12, 0), func(_player: Player) -> void: _fly(i), bird)
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.4
	shape.height = 1.4
	solid.shape = shape
	solid.position.y = 0.7
	add_child(solid)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(player.global_position)
	if at.length() > NEAR:
		return
	for i: int in birds.size():
		_wait[i] -= delta
		if _away[i] or _wait[i] > 0.0:
			continue
		var to := at - birds[i].position
		var turn := wrapf(atan2(to.x, to.z) - birds[i].rotation.y, -PI, PI)
		_wait[i] = randf_range(0.25, 0.9)
		if absf(turn) > 0.12: # In small quick steps, as birds do.
			create_tween().tween_property(birds[i], "rotation:y", birds[i].rotation.y + clampf(turn, -0.7, 0.7), 0.09)


## 1 is folded, 0 spread. `lift` turns the spread wings up, in radians.
func _fold(i: int, much: float, lift := 0.0) -> void:
	_shut[i].visible = much > 0.55
	for k: int in 2:
		var side := 1.0 if k == 0 else -1.0
		var wing := _wings[i][k] as Node3D
		wing.visible = much <= 0.55
		wing.rotation = Vector3(0.10 * much, side * 1.1 * much, side * (lift - 0.9 * much))
		wing.scale = Vector3(lerpf(1.3, 0.75, much), 1.0, lerpf(1.3, 1.0, much))


func _rest(i: int) -> void:
	if i == LIFTED:
		_fold(i, 0.12, 0.95)
	else:
		_fold(i, 1.0)


func _fly(i: int) -> void:
	if _away[i]:
		return
	_away[i] = true
	sound("d89_wings", birds[i].position, -2.0)
	var from := birds[i].position
	var start := atan2(from.x, from.z)
	var tween := create_tween()
	tween.tween_method(func(x: float) -> void:
		var out := sin(x * PI)
		var a := start + smoothstep(0.0, 1.0, x) * TAU
		var far := lerpf(Vector2(from.x, from.z).length(), 3.4, sqrt(out))
		var to := Vector3(sin(a) * far, from.y + 1.7 * out + 0.12 * sin(x * 60.0) * out, cos(a) * far)
		var way := to - birds[i].position
		if way.length() > 0.002 and x < 0.97:
			birds[i].rotation = Vector3(-asin(clampf(way.normalized().y, -0.5, 0.5)), atan2(way.x, way.z), 0.35 * out)
		birds[i].position = to
		_fold(i, 1.0 - smoothstep(0.0, 0.06, x) * (1.0 - smoothstep(0.94, 1.0, x)), 0.85 * sin(x * 88.0) * minf(out * 5.0, 1.0)), 0.0, 1.0, 5.2)
	tween.tween_callback(func() -> void:
		birds[i].position = from
		birds[i].rotation = Vector3(0, birds[i].rotation.y, 0)
		_rest(i)
		_away[i] = false
		sound("d89_coo", from, -4.0))
