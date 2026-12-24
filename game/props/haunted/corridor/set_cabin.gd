extends Prop
## A cabin in the snow. It has been snowing for longer than there have been
## cabins.

var _fire: OmniLight3D
var _heat := 0.45
var _ember: MeshInstance3D
var _wind: AudioStreamPlayer3D
var _crackle: AudioStreamPlayer3D
var _logs := 0


func _ready() -> void:
	var pane := QuadMesh.new()
	pane.size = Vector2(1.4, 1.1)
	var snow := ShaderMaterial.new()
	snow.shader = load("res://game/props/haunted/corridor/snow.gdshader") as Shader
	pane.material = snow
	part(pane, Vector3(0, 1.43, -4.44))
	_ember = box(Vector3(0.2, 0.13, 0.01), Vector3(-1.8, 0.4, -2.985), "#ff7a20 g3")
	_fire = lamp(Vector3(-1.5, 0.75, -2.6), Color("#ff9a48"), 1.0, 5.0)
	lamp(Vector3(0, 1.5, -3.9), Color("#b8ccec"), 0.6, 3.5)
	_wind = loop("loop_museum_wind", Vector3(0, 1.4, -4.4), -8.0, 12.0)
	_wind.autoplay = true
	_crackle = loop("loop_penthouse_fire", Vector3(-1.8, 0.5, -3.3), -10.0, 8.0)
	_crackle.autoplay = true
	handle("Put a log on", Vector3(0.62, 0.8, 0.62), Vector3(-1.8, 0.45, -3.3), _feed)
	handle("Look out", Vector3(1.4, 1.0, 0.1), Vector3(0, 1.45, -4.35), func(_player: Player) -> void:
		Captions.say(self, ["Snow. Past that, more of it.", "A set of footprints comes up to the window. They stop there.", "A long way off there is one lit window. It is the end of a corridor."].pick_random()))
	var journal := Document.new()
	journal.text = "haunted_corridor/cabin"
	journal.position = Vector3(-0.3, 0.742, -3.6)
	journal.rotation.y = -0.2
	add_child(journal)
	Blocks.light_from_probes(self)


func _process(delta: float) -> void:
	_heat = move_toward(_heat, 0.45, delta * 0.02)
	var time := Time.get_ticks_msec() / 1000.0
	_fire.light_energy = _heat * 2.4 * (0.85 + 0.1 * sin(time * 9.0) + 0.07 * sin(time * 23.0))


func _feed(_player: Player) -> void:
	_heat = minf(_heat + 0.35, 1.1)
	_logs += 1
	sound("hotel_lib_log", Vector3(-1.8, 0.5, -3.1), -4.0)
	if _logs % 3 == 0:
		Captions.say(self, "The pile is no smaller.")
