class_name DeepCornerstone
extends Prop
## A dated cornerstone under a crust of lime. Rubbed clean, its date can be read. The
## chamber under the shaft knows which have been read. The face is at +Z.
##
## The lime comes off in patches, from where the player looks. The stone, the lime and the
## crumbs are made by tools/assets/deep_cornerstone.py, and so are the letters.

const ALL := 6
const MODEL := "res://art/models/deep_cornerstone/deep_cornerstone.glb"
const PICTURES := "res://art/textures/deep_cornerstone/"
const FACE := preload("res://game/props/basement/deep/cornerstone.gdshader")
const LIME := preload("res://game/props/basement/deep/lime.gdshader")
## The order of the letters in their sheet, two in a row.
const YEARS: Array[String] = ["1609", "1664", "1791", "1846", "1931", "2091"]
const TINTS: Array[Color] = [Color(1, 1, 1), Color(0.66, 0.68, 0.7), Color(0.78, 0.7, 0.62), Color(0.6, 0.61, 0.62), Color(0.88, 0.86, 0.82), Color(0.8, 0.8, 0.78)]
const TAKES := 2.2 ## Seconds of rubbing.
const FRONT := 0.18

@export var year := "1846"
@export var text := ""
@export var material := "deep_dressed"

var clean := false
var _lime: MeshInstance3D
var _look: ShaderMaterial
var _crumbs: Node3D
var _flakes: CPUParticles3D
var _dust: CPUParticles3D
var _handle: Interactable
var _rubbing: Tween


func _ready() -> void:
	remember()
	Blocks.add_shape(self, "Stone", Vector3(1.05, 0.88, 0.34), Vector3(0, 0.42, 0))
	var parts := (load(MODEL) as PackedScene).instantiate()
	var timber := material.begins_with("deep_wood")
	_piece(parts, "Baulks" if timber else "Block", _face(timber))
	_look = ShaderMaterial.new()
	_look.shader = LIME
	_look.set_shader_parameter(&"lime", load(PICTURES + "lime.webp"))
	_look.set_shader_parameter(&"turned", float(YEARS.find(year) % 2))
	_lime = _piece(parts, "Lime", _look)
	_lime.extra_cull_margin = 0.06 # The shader pushes it out.
	var crumb := StandardMaterial3D.new()
	crumb.albedo_color = Color("7d7667")
	crumb.roughness = 0.95
	_crumbs = _piece(parts, "Crumbs", crumb)
	_flakes = _fall((parts.get_node(^"Flake") as MeshInstance3D).mesh, crumb, 60, 0.75, 6.5)
	parts.free()
	var puff := QuadMesh.new()
	puff.size = Vector2(0.007, 0.007)
	var powder := StandardMaterial3D.new()
	powder.albedo_color = Color("b3ac9b")
	powder.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_dust = _fall(puff, powder, 90, 1.1, 1.4)
	_handle = handle("", Vector3(1.05, 0.9, 0.3), Vector3(0, 0.5, 0.2), _on_used)
	_show()


func _face(timber: bool) -> ShaderMaterial:
	var kind := "baulks" if timber else "block"
	var at := maxi(YEARS.find(year), 0)
	var made := ShaderMaterial.new()
	made.shader = FACE
	made.set_shader_parameter(&"color", load(PICTURES + kind + "_color.webp"))
	made.set_shader_parameter(&"bumps", load(PICTURES + kind + "_normal.webp"))
	made.set_shader_parameter(&"letters", load(PICTURES + "letters.webp"))
	made.set_shader_parameter(&"lime", load(PICTURES + "lime.webp"))
	made.set_shader_parameter(&"cell", Vector2(at % 2, at / 2))
	made.set_shader_parameter(&"tint", Vector3(TINTS[at].r, TINTS[at].g, TINTS[at].b))
	return made


func _piece(parts: Node, id: String, look: Material) -> MeshInstance3D:
	var made := part((parts.get_node(NodePath(id)) as MeshInstance3D).mesh, Vector3.ZERO)
	made.name = id
	made.material_override = look
	return made


## Bits that come off while it is rubbed.
func _fall(mesh: Mesh, look: Material, amount: int, lifetime: float, weight: float) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	made.mesh = mesh
	made.material_override = look
	made.emitting = false
	made.amount = amount
	made.lifetime = lifetime
	made.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	made.direction = Vector3(0, -0.2, 1)
	made.spread = 40.0
	made.initial_velocity_min = 0.1
	made.initial_velocity_max = 0.45
	made.angular_velocity_min = -300.0
	made.angular_velocity_max = 300.0
	made.particle_flag_rotate_y = mesh is ArrayMesh
	made.gravity = Vector3.DOWN * weight
	made.scale_amount_min = 0.35
	made.scale_amount_max = 1.3
	made.position = Vector3(0, 0.45, FRONT + 0.03)
	made.visibility_range_end = 14.0
	add_child(made)
	return made


func _on_used(player: Player) -> void:
	if _rubbing != null and _rubbing.is_running():
		return
	var waters := DeepWaters.of(self)
	if clean:
		_read(waters)
		return
	clean = true
	waters.note("stone:" + year)
	fact("deep_stone_" + year)
	_handle.prompt = "Read the cornerstone"
	_rub(_spot(player))
	await _rubbing.finished
	if is_inside_tree():
		_read(waters)


## Where on the face the player looks: from 0 to 1 across and up.
func _spot(player: Player) -> Vector2:
	var eye := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	if way.z > -0.05:
		return Vector2(0.5, 0.5)
	var hit := eye + way * ((FRONT - eye.z) / way.z)
	return Vector2(clampf(hit.x / 1.07 + 0.5, 0.15, 0.85), clampf(hit.y / 0.885, 0.2, 0.8))


func _rub(spot: Vector2) -> void:
	var across := spot.x if YEARS.find(year) % 2 == 0 else 1.0 - spot.x
	_look.set_shader_parameter(&"from", Vector2(across, 1.0 - spot.y))
	_crumbs.visible = true
	_crumbs.scale = Vector3(1, 0.01, 1)
	var middle := Vector3((spot.x - 0.5) * 1.07, spot.y * 0.885, FRONT + 0.03)
	for bits: CPUParticles3D in [_flakes, _dust]:
		bits.position = middle
		bits.emitting = true
	_rubbing = create_tween()
	_rubbing.tween_method(_wear.bind(middle), 0.0, 1.0, TAKES)
	_rubbing.parallel().tween_property(_crumbs, ^"scale:y", 1.0, TAKES * 0.7).set_delay(TAKES * 0.3)
	for i: int in 3:
		_rubbing.parallel().tween_callback(sound.bind("deep_brush", middle, -4.0, [0.8, 0.88, 0.76][i])).set_delay(i * TAKES * 0.33)
	_rubbing.tween_callback(_show)


## The rubbing hand goes to and fro, so the lime goes by strokes.
func _wear(done: float, middle: Vector3) -> void:
	var strokes := done + sin(done * TAU * 5.0) * 0.022
	_look.set_shader_parameter(&"worn", clampf(strokes, 0.0, 1.0))
	var reach := Vector3(0.08 + 0.42 * done, 0.06 + 0.32 * done, 0.01)
	for bits: CPUParticles3D in [_flakes, _dust]:
		bits.position = middle.lerp(Vector3(0, 0.44, middle.z), done)
		bits.emission_box_extents = reach
		if done > 0.86:
			bits.emitting = false


func _read(waters: DeepWaters) -> void:
	Captions.say(self, "%s. %s." % [year, text.replace("\n", " ").capitalize()], 3.5)
	if waters.count("stone:") == ALL:
		var tween := create_tween()
		tween.tween_interval(3.0)
		await tween.finished
		if is_inside_tree():
			sound("deep_slab", Vector3(0, -3, 0), -6.0, 0.7)
			Captions.say(self, "A stone slab moves on the level below.", 4.0)


func _show() -> void:
	_lime.visible = not clean
	_crumbs.visible = clean
	_crumbs.scale = Vector3.ONE
	_look.set_shader_parameter(&"worn", 0.0)
	_handle.prompt = "Read the cornerstone" if clean else "Rub the stone clean"


func capture() -> Dictionary:
	return {"clean": clean}


func restore(state: Dictionary) -> void:
	if _rubbing != null:
		_rubbing.kill()
	clean = state.clean
	_show()
