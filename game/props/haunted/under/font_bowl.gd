class_name HauntedFont
extends Prop
## A bowl of black water that answers every footstep in the crypt with a ring.
## Stand still, and somebody else is walking.

const TOP := 0.93
const STILL := 5.0 # Seconds before the other steps begin.

var steps_heard := 0
## The steps of the one nobody sees: 1 is the farthest.
var stranger_steps := 0

var _water: ShaderMaterial
var _rings: Array[Vector4] = []
var _next := 0
var _clock := 0.0
var _quiet := 0.0
var _player: Player


func _ready() -> void:
	_water = ShaderMaterial.new()
	_water.shader = load(HauntedUnder.FOLDER + "font_water.gdshader") as Shader
	_rings.resize(8)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.3
	disc.bottom_radius = 0.3
	disc.height = 0.01
	disc.material = _water
	part(disc, Vector3(0, TOP, 0))
	handle("Touch the water", Vector3(0.6, 0.12, 0.6), Vector3(0, TOP + 0.04, 0), func(_by: Player) -> void:
		drip(1.4, Vector2(0, 0.06))
		sound("haunted_under_water", Vector3(0, TOP, 0), -4.0)
		Captions.say(self, "Cold as a doorknob." if randi() % 2 == 0 else "For a moment there are two faces in it."))


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.distance(global_position) > 14.0:
		return
	if _player == null:
		_player = house.player()
		_player.stepped.connect(_on_step)
	_clock += delta
	_water.set_shader_parameter(&"now", _clock)
	_quiet += delta
	if _quiet > STILL + stranger_steps * 0.72 and stranger_steps < 9 and house.distance(global_position) < 5.0 and not house.is_at_peace():
		stranger_steps += 1
		drip(0.12 + stranger_steps * 0.13)
		sound("haunted_under_water", Vector3(0, TOP, 0), -30.0 + stranger_steps * 1.6, 0.7)
		if stranger_steps == 9: # They have arrived.
			house.gutter(global_position, 6.0, 2.5)


## Starts a ring in the water.
func drip(strength: float, at := Vector2.ZERO) -> void:
	_rings[_next] = Vector4(at.x, at.y, _clock, strength)
	_next = (_next + 1) % _rings.size()
	_water.set_shader_parameter(&"rings", _rings)


func _on_step(speed: float) -> void:
	_quiet = 0.0
	stranger_steps = 0
	var away := global_position.distance_to(_player.global_position)
	if away < 12.0:
		steps_heard += 1
		drip(clampf(speed / 3.0, 0.3, 1.5) * clampf(1.2 - away / 11.0, 0.12, 1.0))
