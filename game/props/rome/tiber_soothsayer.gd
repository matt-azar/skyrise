class_name RomeTiberSoothsayer
extends Prop
## The booth of the man who dreams. A veiled figure sits at the back of it and says one thing,
## three ways. It turns toward whoever asked, once they have looked away. On the Ides, by
## the wax calendar beside it, it has something else to say.

const READINGS := 3

var asked := 0

var _figure: Node3D
var _voice: Voice
var _handle: Interactable


func _ready() -> void:
	_figure = pivot(Vector3(0, 0.18, -0.55))
	var veiled := (load("res://art/models/rome_seated/rome_seated.glb") as PackedScene).instantiate() as Node3D
	_figure.add_child(veiled)
	for node: Node in veiled.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = Color(0.17, 0.15, 0.19)
		cloth.vertex_color_use_as_albedo = true
		cloth.roughness = 1.0
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.material_override = cloth
	Blocks.light_from_probes(veiled)
	box(Vector3(0.62, 0.42, 0.5), Vector3(0, 0.21, -0.05), "#1d1a22 r1", _figure)
	_voice = Voice.add_to(self, Vector3(0, 1.35, -0.45))
	_handle = handle("Ask what is coming", Vector3(1.0, 1.1, 0.6), Vector3(0, 1.15, -0.35), _ask)
	remember()


func is_the_ides() -> bool:
	var rome := Rome.of(self)
	return rome != null and int(rome.memory.get("day", 14)) == 15


func _ask(player: Player) -> void:
	if _voice.is_speaking():
		return
	var rome := Rome.of(self)
	if is_the_ides():
		_voice.speak("rome_tiber/are_come")
		await _voice.said
		if is_the_ides():
			_voice.speak("rome_tiber/not_gone")
	else:
		_voice.speak("rome_tiber/beware_%d" % (asked % READINGS + 1))
	asked += 1
	if rome != null:
		var where := to_local(player.global_position)
		rome.tell(&"soothsayer", {"asked": asked})
		rome.when_unseen(self, Vector3(0, 1.3, -0.5), func() -> void:
			_figure.rotation.y = clampf(atan2(where.x, where.z + 0.55), -0.9, 0.9))


func capture() -> Dictionary:
	return {"asked": asked}


func restore(state: Dictionary) -> void:
	asked = int(state.get("asked", asked))
