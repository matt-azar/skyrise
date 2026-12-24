class_name RomeCapitolLantern
extends Prop
## "Men, all in fire, walk up and down the streets." A bronze lantern pierced with
## walking men. The heat of the wick turns it.

const SPEED := 0.55
const RADIUS := 0.2
const NOTICED := 1.5

var lit := false

var _drum: Node3D
var _material: ShaderMaterial
var _light: OmniLight3D
var _touch: Interactable
var _voice: Voice
var _speed := 0.0
var _watched := 0.0


func _ready() -> void:
	_drum = pivot(Vector3(0, 0.08, 0))
	_material = ShaderMaterial.new()
	_material.shader = load("res://game/props/rome/capitol_lantern.gdshader") as Shader
	_material.set_shader_parameter(&"men", load(RomeCapitol.ART + "men.png") as Texture2D)
	var side := CylinderMesh.new()
	side.top_radius = RADIUS
	side.bottom_radius = RADIUS
	side.height = 0.42
	side.cap_top = false
	side.cap_bottom = false
	side.radial_segments = 48
	side.material = _material
	part(side, Vector3(0, 0.21, 0), _drum)
	var vanes: Array = []
	for i: int in 10:
		vanes.append([Blocks.rounded_mesh(Vector3(0.05, 0.004, 0.17), 0.001, RomeCapitol.BRONZE), Transform3D(Basis(Vector3.UP, TAU * i / 10.0) * Basis(Vector3.BACK, 0.6), Basis(Vector3.UP, TAU * i / 10.0) * Vector3(0, 0.43, 0.1))])
	for y: float in [0.0, 0.42]:
		var hoop := PackedVector3Array()
		for i: int in 33:
			hoop.append(Vector3(cos(TAU * i / 32.0) * (RADIUS + 0.003), y, sin(TAU * i / 32.0) * (RADIUS + 0.003)))
		vanes.append([Shapes.tube(hoop, 0.009, Blocks.material(RomeCapitol.GOLD), 6), Transform3D.IDENTITY])
	part(RomeCapitol.joined(vanes), Vector3.ZERO, _drum)
	_light = lamp(Vector3(0, 0.3, 0.45), Color("ff8a3a"), 0.9, 3.6)
	_touch = handle("", Vector3(0.5, 0.7, 0.5), Vector3(0, 0.36, 0), func(_player: Player) -> void:
		sound("rome_snuff" if lit else "rome_light", Vector3(0, 0.2, 0), -5.0)
		_show(not lit))
	_voice = Voice.add_to(self, Vector3(0, 0.4, 0.3))
	remember()
	_show(lit)


func _process(delta: float) -> void:
	_speed = move_toward(_speed, SPEED if lit else 0.0, delta * 0.22)
	_drum.rotate_y(_speed * delta)
	if lit and _speed >= SPEED:
		_watched += delta
		if _watched >= NOTICED and not RomeCapitol.seen(self).has("men"):
			RomeCapitol.saw(self, "men", _voice)
	if not lit and _speed <= 0.0:
		set_process(false)


func _show(now: bool) -> void:
	lit = now
	_watched = 0.0
	_material.set_shader_parameter(&"lit", 1.0 if now else 0.0)
	_light.visible = now
	_touch.prompt = "Put out the lantern" if now else "Light the lantern"
	if now:
		set_process(true)


func capture() -> Dictionary:
	return {"lit": lit}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("lit", false)))
	_speed = SPEED if lit else 0.0
