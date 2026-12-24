class_name VaultGenerator
extends Prop
## The shelter's generator: open the fuel, prime it, pull the cord. While it runs,
## the shelter's own lamps are bright, whatever the building does.

const PRIMES := 3

var fuel := false
var primed := 0
var running := false

var _engine: AudioStreamPlayer3D
var _valve: Node3D
var _bulb: MeshInstance3D
var _cord: Node3D
var _shaker: Node3D
var _light: MeshInstance3D
var _fuel_handle: Interactable
var _cord_handle: Interactable


func _ready() -> void:
	remember()
	add_to_group(&"vault_dynamos")
	_shaker = pivot(Vector3.ZERO)
	rounded(Vector3(1.0, 0.6, 0.62), 0.03, Vector3(-0.45, 0.68, 0), "#55654f r0.5 m0.2", _shaker)
	for i: int in 9:
		box(Vector3(0.02, 0.44, 0.66), Vector3(-0.85 + i * 0.1, 0.7, 0), "#4a5945 r0.5 m0.2", _shaker)
	cylinder(0.3, 0.75, Vector3(0.5, 0.72, 0), "#3c4246 r0.45 m0.5", _shaker).rotation.z = PI / 2.0
	for i: int in 6:
		var fin := cylinder(0.315, 0.03, Vector3(0.24 + i * 0.1, 0.72, 0), "#2f3438 r0.45 m0.5", _shaker)
		fin.rotation.z = PI / 2.0
	rounded(Vector3(0.7, 0.3, 0.4), 0.05, Vector3(-0.45, 1.16, 0), "#e2b834 r0.45", _shaker)
	cylinder(0.05, 0.05, Vector3(-0.2, 1.33, 0), "steel", _shaker)
	tube([Vector3(-0.95, 0.85, -0.1), Vector3(-1.15, 0.9, -0.2), Vector3(-1.2, 1.4, -0.35), Vector3(-1.2, 4.4, -0.35)], 0.05, "basement_rust")
	BarMesh.merge(_shaker)
	_valve = pivot(Vector3(-0.62, 0.93, 0.36))
	box(Vector3(0.12, 0.025, 0.02), Vector3(0.03, 0, 0), "#c23a2c r0.4", _valve)
	_bulb = ball(0.05, Vector3(-0.3, 0.86, 0.36), "#2a2c2e r0.7")
	_cord = pivot(Vector3(0.05, 0.86, 0.36))
	box(Vector3(0.12, 0.03, 0.03), Vector3.ZERO, "#16171a r0.5", _cord)
	_light = ball(0.02, Vector3(0.25, 1.1, 0.22), "#2a1512 r0.3")
	_fuel_handle = handle("", Vector3(0.24, 0.16, 0.14), Vector3(-0.6, 0.93, 0.38), func(_player: Player) -> void:
		fuel = not fuel
		sound("aquarium_valve", _valve.position, -8.0)
		if not fuel and running:
			_stop()
		_show())
	handle("Prime", Vector3(0.16, 0.16, 0.14), Vector3(-0.3, 0.86, 0.38), func(_player: Player) -> void:
		sound("aquarium_suckers", _bulb.position, -10.0, 0.8)
		var tween := create_tween()
		tween.tween_property(_bulb, "scale", Vector3(1.05, 0.55, 1.05), 0.1)
		tween.tween_property(_bulb, "scale", Vector3.ONE, 0.2)
		if fuel:
			primed = mini(primed + 1, PRIMES)
		Captions.say(self, "It is dry. Open the fuel first." if not fuel else "It is primed. Pull the cord." if primed >= PRIMES else "Prime it again.", 1.8))
	_cord_handle = handle("", Vector3(0.24, 0.2, 0.16), Vector3(0.06, 0.86, 0.38), func(_player: Player) -> void: pull())
	_engine = loop("loop_vault_generator", Vector3(0, 0.8, 0), -2.0, 30.0)
	set_process(false)
	_show()


func capture() -> Variant:
	return {"fuel": fuel, "primed": primed, "running": running}


func restore(state: Variant) -> void:
	var data := state as Dictionary
	fuel = bool(data.get("fuel", false))
	primed = int(data.get("primed", 0))
	if bool(data.get("running", false)):
		FloorManager.when_complete(_run)
	_show()


func current() -> float:
	return 1.0 if running else 0.0


func pull() -> void:
	if running:
		_stop()
		return
	sound("vault_starter", _cord.position, -2.0)
	var tween := create_tween()
	tween.tween_property(_cord, "position:z", 0.85, 0.22).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_cord, "position:z", 0.36, 0.5)
	if fuel and primed >= PRIMES:
		tween.tween_callback(_run)
	else:
		tween.tween_callback(func() -> void: Captions.say(self, "It coughs and stops."))


func _run() -> void:
	running = true
	_engine.play()
	set_process(true)
	_show()
	VaultDynamo.tell(self)
	Captions.say(self, "The generator is running. The shelter's lamps come on.")


func _stop() -> void:
	running = false
	primed = 0
	_engine.stop()
	set_process(false)
	_shaker.position = Vector3.ZERO
	_show()
	VaultDynamo.tell(self)


func _process(_delta: float) -> void:
	if VaultKit.near(self, 12.0):
		_shaker.position = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.0015


func _show() -> void:
	_valve.rotation.z = -PI / 2.0 if fuel else 0.0
	_fuel_handle.prompt = "Close the fuel" if fuel else "Open the fuel"
	_cord_handle.prompt = "Stop the generator" if running else "Pull the cord"
	_light.material_override = Blocks.material("#7dff8a r0.3 g2" if running else "#2a1512 r0.3")
