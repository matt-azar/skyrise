extends PenthouseTerraceProp
## A brass weather vane on a post, with the rain gauge that A.V. reads each morning.

const GAUGE := Vector3(0.13, 1.18, 0.02)

var _vane: Node3D
var _spin := 0.0
var _clock := 0.0
var _emptied := false


func _ready() -> void:
	remember()
	_vane = pivot(Vector3(0, 2.02, 0))
	tube([Vector3(-0.3, 0, 0), Vector3(0.34, 0, 0)], 0.007, "pent_brass", _vane)
	part(Shapes.prism(PackedVector2Array([Vector2(0.42, 0), Vector2(0.3, 0.06), Vector2(0.33, 0), Vector2(0.3, -0.06)]), 0.006, Blocks.material("pent_brass")), Vector3.ZERO, _vane)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.2, 0), Vector2(-0.3, 0.1), Vector2(-0.42, 0.1), Vector2(-0.34, 0), Vector2(-0.42, -0.1), Vector2(-0.3, -0.1)]), 0.006, Blocks.material("pent_brass")), Vector3.ZERO, _vane)
	# A swift, wings back.
	part(Shapes.prism(PackedVector2Array([Vector2(0.17, 0.12), Vector2(0.1, 0.145), Vector2(0.02, 0.15), Vector2(-0.12, 0.27), Vector2(-0.05, 0.14),
			Vector2(-0.18, 0.12), Vector2(-0.1, 0.1), Vector2(-0.01, 0.08), Vector2(0.08, 0.09)]), 0.008, Blocks.material("pent_brass")), Vector3.ZERO, _vane)
	tube([Vector3(0, -0.04, 0), Vector3(0, 0.09, 0)], 0.006, "pent_brass", _vane)
	ball(0.022, Vector3(0, -0.03, 0), "pent_brass", _vane)
	handle("Spin the weather vane", Vector3(0.8, 0.4, 0.8), Vector3(0, 2.08, 0), func(_player: Player) -> void:
		_spin = 9.0
		sound("penthouse_terrace_creak", Vector3(0, 2, 0), -14.0, 1.5))
	cylinder(0.03, 0.2, GAUGE, "#d8e4e8 r0.05 a0.28")
	var drop := cylinder(0.026, 0.076, GAUGE + Vector3(0, -0.06, 0), "#9cc4d0 r0.05 a0.5")
	var gauge := handle("Read the rain gauge", Vector3(0.12, 0.26, 0.12), GAUGE, func(_player: Player) -> void:
		if not _emptied:
			Captions.say(self, "9.4 mm. The deck is dry.")
			return
		Captions.say(self, "9.4 mm. You emptied it." ))
	var tip := handle("Empty the rain gauge", Vector3(0.14, 0.12, 0.14), GAUGE + Vector3(0, -0.2, 0), func(_player: Player) -> void: pass)
	tip.used.connect(func(_player: Player) -> void:
		_emptied = true
		drop.hide()
		sound("penthouse_terrace_pour", GAUGE, -12.0, 1.4)
		# It is full again by the time anybody looks away and back.
		await get_tree().create_timer(9.0, false).timeout
		drop.show())
	gauge.name = "Gauge"


func capture() -> Variant:
	return _emptied


func restore(state: Variant) -> void:
	_emptied = bool(state)


func _process(delta: float) -> void:
	if not near(25.0):
		return
	_clock += delta
	_spin = lerpf(_spin, 0.0, 1.0 - exp(-0.6 * delta))
	var wander := 2.4 + sin(_clock * 0.31) * 0.35 + sin(_clock * 0.83) * 0.12
	_vane.rotation.y += _spin * delta
	if _spin < 1.0:
		_vane.rotation.y = lerp_angle(_vane.rotation.y, wander, 1.0 - exp(-0.9 * delta))
