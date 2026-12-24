extends Prop
## The barber's pole. A switch under it sets it turning.

var turning := true

var _drum: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_drum = MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.075
	mesh.bottom_radius = 0.075
	mesh.height = 0.66
	var stripes := ShaderMaterial.new()
	stripes.shader = load("res://game/props/basement/subway/barber_pole.gdshader")
	mesh.material = stripes
	_drum.mesh = mesh
	_drum.position = Vector3(0, 0.45, 0.16)
	add_child(_drum)
	_handle = handle("", Vector3(0.26, 1.0, 0.3), Vector3(0, 0.42, 0.16), func(_player: Player) -> void:
		turning = not turning
		sound("click", Vector3(0, 0.1, 0.1), -8.0)
		_show())
	Basement.of(self).power_changed.connect(func(_on: bool) -> void: _show())
	_show()


func capture() -> Variant:
	return turning


func restore(state: Variant) -> void:
	turning = bool(state)
	_show()


func _show() -> void:
	_handle.prompt = "Stop the pole" if turning else "Start the pole"
	set_process(turning and Basement.of(self).power())


func _process(delta: float) -> void:
	_drum.rotation.y += delta * 1.6
