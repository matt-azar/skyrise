class_name FinaleGate
extends Prop
## A way from one level of the finale to the next, or back. The player walks through it
## toward -Z, and comes out of the one that leads back, facing +Z. The way on is shut
## until the level's act is done.
##
## A level can hide this in something else: set `bare` to leave out the stone, or call
## `go()` from a script, such as a ride that ends in the level below.

@export var leads_to := 0
## The color of the carved stone. Empty takes the usual one of the set.
@export var stone := ""
## Only the place, without posts or a slab.
@export var bare := false

## The two carved figures beside it.
@export var guards := true

const MODEL := "res://art/models/finale_rock/%s.glb"
const DARK := preload("res://game/finale/gate_dark.gdshader") ## In the Inferno: a stair in the rock.
const SMOKE := preload("res://game/finale/gate_smoke.gdshader") ## In Paradiso.
const STAIR := preload("res://game/finale/gate_stair.gdshader") ## In Purgatorio: a stair in warm light.
const GILT := preload("res://game/finale/finale_gilt.gdshader")
const WIDE := 1.4
const TALL := 2.4
const DEEP := 1.4
const SINKING := 2.6 ## Seconds. The sound of the slab is as long.

var _slab: Node3D
var _solid: CollisionShape3D
var _was_out := false # The player has stood in front, so they mean to go in.


func _ready() -> void:
	add_to_group(&"finale_gates")
	if not bare:
		_build()
	var finale := Finale.of(self)
	finale.news.connect(func(what: StringName) -> void:
		if what == &"act_done":
			_open(true))
	_open(false)


## Whether this goes on, rather than back.
func is_way_on() -> bool:
	var order := Finale.levels()
	return order.find(leads_to) > order.find(FloorManager.containing(self).level)


func is_open() -> bool:
	return not is_way_on() or Finale.act_is_done(FloorManager.containing(self).level)


func go() -> void:
	Finale.of(self).cross(leads_to)


## Puts a player who comes through in front.
func receive(player: Player) -> void:
	_was_out = false
	player.place(to_global(Vector3(0, 0.03, 1.1)), global_rotation.y + PI, 0.0)


func _physics_process(_delta: float) -> void:
	var finale := Finale.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or finale.crossing or not is_open():
		return
	var at := to_local(player.global_position)
	if at.z > 0.2:
		_was_out = true
	elif _was_out and at.z < -0.35 and at.z > -DEEP and absf(at.x) < WIDE / 2.0 and absf(at.y) < 1.5:
		_was_out = false
		go()


func _build() -> void:
	var realm := Finale.realm_of(FloorManager.containing(self).level)
	var kind := realm if realm in ["purgatorio", "paradiso"] else "inferno"
	var material := _gilt() if kind == "paradiso" else FinaleFigures.stone(Color(stone if not stone.is_empty() else {"inferno": "#6d6670", "purgatorio": "#d8d0c4"}[kind] as String), 0.8, 0.0, 0.35 if kind == "purgatorio" else 0.1)
	_carve(self, "gate_" + kind, material)
	for side: float in [-1.0, 1.0]:
		_block(Vector3(0.62, 3.0, DEEP + 0.4), Vector3(side * (WIDE / 2.0 + 0.31), 1.5, -DEEP / 2.0 + 0.15))
		if not guards or kind == "paradiso": # Nobody has a body there.
			continue
		var guard := FinaleFigures.one("standing_hooded" if kind == "inferno" else "standing_robed", material)
		guard.position = Vector3(side * 1.95, 0.0, 0.1)
		guard.rotation.y = side * -0.35
		add_child(guard)
		_block(Vector3(0.55, 1.8, 0.55), guard.position + Vector3.UP * 0.9)
	_block(Vector3(WIDE, 0.6, DEEP), Vector3(0, TALL + 0.3, -DEEP / 2.0))
	_block(Vector3(WIDE, TALL, 0.1), Vector3(0, TALL / 2.0, -DEEP - 0.05))
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE + 0.1, TALL)
	var dark := part(quad, Vector3(0, TALL / 2.0, -DEEP + 0.03))
	var smoke := ShaderMaterial.new()
	smoke.shader = {"inferno": DARK, "purgatorio": STAIR, "paradiso": SMOKE}[kind] as Shader
	if kind != "paradiso":
		smoke.set_shader_parameter(&"up", 1.0 if is_way_on() == (kind == "purgatorio") else -1.0)
	dark.material_override = smoke
	if not is_way_on():
		return
	_slab = pivot(Vector3(0, 0, -0.3))
	_carve(_slab, "slab_" + kind, material)
	_solid = _block(Vector3(WIDE, TALL, 0.16), Vector3(0, TALL / 2.0, -0.33))


## Lapis and gold leaf. `stone` is another color for the lapis.
func _gilt() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = GILT
	material.set_shader_parameter(&"seen", Vector2.ONE)
	material.set_shader_parameter(&"second_meters", 0.11)
	material.set_shader_parameter(&"rock_color", load("res://art/textures/hotel_marble_white/color.jpg"))
	material.set_shader_parameter(&"rock_normal", load("res://art/textures/hotel_marble_white/normal.jpg"))
	material.set_shader_parameter(&"tint", Color(stone if not stone.is_empty() else "#1c3f86")) # Most of it lies in shade.
	return material


func _carve(under: Node3D, model: String, material: Material) -> void:
	var land := (load(MODEL % model) as PackedScene).instantiate()
	for piece: Node in land.find_children("part_*", "MeshInstance3D", true, false):
		var copy := part((piece as MeshInstance3D).mesh, Vector3.ZERO, under)
		copy.material_override = material
	land.free()


func _block(size: Vector3, at: Vector3) -> CollisionShape3D:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	solid.shape = shape
	solid.position = at
	add_child(solid)
	return solid


func _open(slowly: bool) -> void:
	if _slab == null or not is_open():
		return
	_solid.disabled = true
	if slowly:
		sound("finale_slab", Vector3(0, 0.4, 0), -5.0)
		create_tween().tween_property(_slab, "position:y", -TALL - 0.3, SINKING).set_trans(Tween.TRANS_QUAD)
	else:
		_slab.position.y = -TALL - 0.3
