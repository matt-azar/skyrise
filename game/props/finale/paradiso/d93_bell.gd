class_name D93Bell
extends Prop
## The bell of the cloister, which has no clapper. The rope swings it without a sound,
## and the lights over the garth fly up at it, as jackdaws do.

const WEIGHT := 1.9 ## How fast it swings, as a pendulum.

var swing := 0.0
var speed := 0.0

var _bell: Node3D
var _rope: Node3D
var _pulled := 0.0
var _startle := 0.0


func _ready() -> void:
	var hall := D93Hall.of(self)
	_bell = pivot(Vector3(0, 3.02, 0))
	var bronze := hall.metal(1.0, Color("#eadcc0"), 0.9)
	part(D93Hall.model("bell"), Vector3(0, -0.12, 0), _bell).material_override = bronze
	var bar := part(D93Hall.model("rung_far"), Vector3(0, 0, 0), _bell)
	bar.material_override = bronze
	bar.scale = Vector3(1.62, 1.1, 1.1)
	_rope = pivot(Vector3(0.62, 3.0, 0))
	tube([Vector3(0, 0.0, 0), Vector3(0.01, -0.8, 0), Vector3(-0.01, -1.7, 0.01), Vector3(0, -2.02, 0)], 0.011, "#c9b183 r0.95", _rope)
	rounded(Vector3(0.05, 0.16, 0.05), 0.02, Vector3(0, -1.92, 0), "#8b6b3c r0.9", _rope)
	handle("Pull the rope", Vector3(0.26, 0.9, 0.26), Vector3(0.62, 1.3, 0), func(_player: Player) -> void: pull())


func pull() -> void:
	_pulled = 1.0
	speed += 1.7
	_startle = 1.0


func _process(delta: float) -> void:
	if swing == 0.0 and speed == 0.0 and _pulled <= 0.0 and _startle <= 0.0:
		return
	speed += (-sin(swing) * WEIGHT * WEIGHT * 1.6 - speed * 0.16) * delta
	swing += speed * delta
	if absf(swing) < 0.002 and absf(speed) < 0.002:
		swing = 0.0
		speed = 0.0
	_bell.rotation.x = swing
	_pulled = maxf(_pulled - delta * 1.4, 0.0)
	_rope.position.y = 3.0 - 0.22 * sin(_pulled * PI) + swing * 0.12
	_startle = maxf(_startle - delta / 14.0, 0.0)
	D93Hall.of(self).flocks[0].set_shader_parameter(&"startle", smoothstep(0.0, 0.25, _startle) * smoothstep(1.0, 0.93, _startle) * 1.6)
