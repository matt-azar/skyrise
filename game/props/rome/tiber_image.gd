class_name RomeTiberImage
extends Prop
## An image of Caesar's, decked for the feast with a scarf. Flavius wants them stripped,
## and somebody else will always put them back. The tribunes speak up about it until
## Casca brings the news that they are "put to silence".

const GROUP := &"rome_tiber_image"
const SCARF := preload("res://game/props/rome/tiber_scarf.gdshader")
const PULLING: Array[String] = ["disrobe", "may_we", "no_matter", "", "feathers"]

@export var figure := "standing"
@export var plinth := 0.5
@export var medal := Vector3(0.1, 1.37, 0.2)
@export var hold := Vector3(0.9, 0.95, 0.6)

var decked := true

var _cloth: ShaderMaterial
var _disc: Node3D
var _handle: Interactable
var _voice: Voice
var _tween: Tween


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	dull(self)
	var path := "res://art/models/rome_tiber_scarf_%s/rome_tiber_scarf_%s.glb" % [figure, figure]
	var scarf := (load(path) as PackedScene).instantiate() as Node3D
	scarf.position.y = plinth
	add_child(scarf)
	_cloth = ShaderMaterial.new()
	_cloth.shader = SCARF
	var small := figure == "bust"
	_cloth.set_shader_parameter(&"heap", Vector3(0.08, -plinth, 0.52 if small else 1.0))
	_cloth.set_shader_parameter(&"size", 0.75 if small else 1.0)
	for node: Node in scarf.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.material_override = _cloth
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		mesh.extra_cull_margin = 1.5
	_disc = pivot(Vector3.ZERO)
	var size := 0.032 if small else 0.062
	var plate := cylinder(size, 0.012, Vector3.ZERO, "#b8923f r0.35 m0.9", _disc)
	plate.rotation.x = PI / 2.0
	var rim: Array[Vector3] = []
	for i: int in 17:
		rim.append(Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0.09) * Vector3(size, size, 0.1))
	tube(rim, 0.004, "#8a6420 r0.4 m0.9", _disc)
	words("C", size * 1.5, Vector3(0, 0, 0.0075), Color("4a3210"), "serif_bold", _disc)
	_handle = handle("", hold, Vector3(0, plinth + medal.y - (0.0 if small else 0.18), 0.12), _on_used)
	_voice = Voice.add_to(self, Vector3(0, 1.7, 1.0))
	remember()
	_show(1.0 if not decked else 0.0)


## Veiled marble comes out glaring under a torch. This turns it down.
static func dull(prop: Node, tint := Color(0.56, 0.54, 0.50)) -> void:
	for node: Node in prop.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		if mesh != null and String(node.name).begins_with("rome_") and mesh.get_surface_count() == 1:
			var stone := mesh.surface_get_material(0).duplicate() as StandardMaterial3D
			stone.albedo_color = tint
			(node as MeshInstance3D).material_override = stone


func _on_used(_player: Player) -> void:
	decked = not decked
	sound("rome_tiber_cloth", Vector3(0, plinth + 1.0, 0.4), -3.0 if not decked else -8.0, 1.0 if not decked else 1.25)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_show, 1.0 if decked else 0.0, 0.0 if decked else 1.0, 1.15)
	_answer()


## How many images stand bare.
func bare() -> int:
	return get_tree().get_nodes_in_group(GROUP).filter(func(image: RomeTiberImage) -> bool: return not image.decked).size()


func _answer() -> void:
	var rome := Rome.of(self)
	var all := get_tree().get_nodes_in_group(GROUP)
	var count := bare()
	var silent := rome != null and bool(rome.memory.get("tribunes_silent", false))
	for image: RomeTiberImage in all:
		image._voice.quiet()
	if rome != null:
		rome.tell(&"images", {"bare": count, "of": all.size()})
	if not decked:
		if count == all.size():
			_voice.speak("rome_tiber/" + ("silence" if silent else "feathers"))
			if rome != null and not silent:
				rome.memory["tribunes_silent"] = true
				await _voice.said
				await get_tree().create_timer(2.5, false).timeout
				if is_inside_tree() and not _voice.is_speaking():
					_voice.speak("rome_tiber/silence")
			if is_inside_tree():
				Rome.play(self, "1.1")
		elif not silent and count <= 3:
			_voice.speak("rome_tiber/" + PULLING[count - 1])
	elif not silent:
		if count == all.size() - 1 or count == 0:
			_voice.speak("rome_tiber/stones")
	elif count == 0:
		sound("rome_tiber_shout_1", Vector3(0, 2, 4), -14.0)
		Captions.say(self, "Nobody objects. They have been put to silence.")


func _show(fall: float) -> void:
	_cloth.set_shader_parameter(&"fall", fall)
	_handle.prompt = "Pull off Caesar's scarf" if decked else "Put the scarf back"
	var up := medal + Vector3.UP * plinth
	var low := Vector3(0.22, 0.02, 0.62 if figure == "bust" else 1.12)
	var part_way := smoothstep(0.25, 1.0, fall)
	_disc.position = up.lerp(low, part_way) + Vector3(0, 0.2, 0.3) * sin(part_way * PI)
	_disc.rotation = Vector3(lerpf(-0.2, -PI / 2.0 + 0.12, part_way), lerpf(signf(medal.x) * 0.44, 0.6, part_way), 0)


func capture() -> Dictionary:
	return {"decked": decked}


func restore(state: Dictionary) -> void:
	decked = bool(state.get("decked", decked))
	_show(0.0 if decked else 1.0)
