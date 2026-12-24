class_name RomeHeavensLightning
extends Prop
## The flash box: a candle at the end of a tin tray, and powdered resin to throw through it.
## The lightning over Rome is this. When the storm below flashes by itself, so does the box,
## if nobody has their eye on it.

const FLAME := Vector3(0, 1.42, 0)

var times := 0

var _burst: Node3D
var _tray: Node3D
var _light: OmniLight3D
var _left := 0.0
var _own := false


func _enter_tree() -> void:
	add_to_group(&"rome_heavens_lightning")


func _ready() -> void:
	RomeFlame.add(self, FLAME + Vector3(0, -0.02, 0), 0.1)
	_burst = pivot(FLAME)
	for i: int in 7: # A fan of fire, thrown up from the candle.
		var angle := (i - 3) * 0.33
		var one := RomeFlame.add(_burst, Vector3(sin(angle) * 0.24, cos(angle) * 0.2 - 0.12, (i % 3 - 1) * 0.08), 0.7 - absf(i - 3) * 0.08)
		one.name = "Fire%d" % i
	_burst.visible = false
	_light = lamp(FLAME + Vector3(0, 0.4, 0.3), Color("dfe6ff"), 0.0, 13.0)
	_light.visible = false
	_tray = pivot(Vector3(0.34, 1.3, 0.05))
	box(Vector3(0.34, 0.012, 0.11), Vector3(0.12, 0, 0), "#6d6f6c r0.5 m0.7", _tray)
	box(Vector3(0.012, 0.04, 0.11), Vector3(0.29, 0.02, 0), "#6d6f6c r0.5 m0.7", _tray)
	box(Vector3(0.18, 0.012, 0.08), Vector3(0.08, 0.01, 0), "#c98a2e r0.8", _tray)
	cylinder(0.014, 0.2, Vector3(0.38, 0, 0), "#8a5a34 r0.5", _tray).rotation.z = PI / 2.0
	RomeHeavensKit.merge(_tray)
	handle("Throw resin at the flame", Vector3(0.9, 0.7, 0.5), FLAME + Vector3(0, -0.1, 0.1), func(_player: Player) -> void: work())
	var rome := Rome.of(self)
	if rome != null:
		rome.lightning.connect(_answer.bind(rome))
	set_process(false)


## One flash, here and over Rome.
func work(_now := true, _kept := true) -> void:
	times += 1
	_flash()
	var rome := Rome.of(self)
	if rome != null:
		_own = true
		rome.strike(0.95)
		_own = false


func _answer(strength: float, rome: Rome) -> void:
	if _own or not RomeHeavensKit.is_near(self) or rome.is_watched(to_global(FLAME)):
		return
	_flash()
	var run := RomeHeavens.machine(self, &"run")
	if run != null and strength > 0.3:
		run.call("release_unseen")


func _flash() -> void:
	sound("rome_heavens_flash", FLAME, -3.0, randf_range(0.93, 1.07))
	_left = 1.0
	_burst.visible = true
	_light.visible = true
	set_process(true)


func _process(delta: float) -> void:
	_left = maxf(_left - delta / 0.75, 0.0)
	var up := 1.0 - _left
	_burst.scale = Vector3.ONE * (0.5 + 1.6 * sqrt(up)) * clampf(_left * 3.0, 0.01, 1.0)
	_burst.position = FLAME + Vector3.UP * up * 0.5
	_light.light_energy = 3.2 * _left * _left
	_tray.rotation.z = -0.6 * sin(minf(up * 3.0, 1.0) * PI)
	if _left <= 0.0:
		_burst.visible = false
		_light.visible = false
		set_process(false)
