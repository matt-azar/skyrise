extends Prop
## A handwheel on a big pipe. Turning it lets a breath of steam go somewhere
## and drops the pipe's note, or raises it again.

@export var at := Vector3(0, 1.6, 0.62)
@export var size := 0.75

var shut := false

var _wheel: Node3D
var _hum: AudioStreamPlayer3D
var _steam: CPUParticles3D
var _handle: Interactable
var _turning := false


func _ready() -> void:
	remember()
	_wheel = pivot(at)
	var made := BowlingAssembly.new()
	var ring := PackedVector3Array()
	for i: int in 21:
		ring.append(Vector3(cos(TAU * i / 20.0), sin(TAU * i / 20.0), 0) * size / 2.0)
	made.tube(ring, 0.016, "#7a1d14 r0.4", 6)
	for i: int in 3:
		made.box(Vector3(size, 0.022, 0.018), Vector3.ZERO, "#7a1d14 r0.4", Vector3(0, 0, i * 60))
	made.cylinder(0.05, 0.05, Vector3.ZERO, PlantKit.BRASS, Vector3(90, 0, 0))
	part(made.build(), Vector3.ZERO, _wheel).visibility_range_end = 40.0
	_hum = loop("loop_plant_pipe", at, -22.0, 9.0)
	_steam = PlantKit.steam(self, at + Vector3(0, size * 0.3, -0.2), Vector3(0.4, 1, 0.3), 16, 1.6)
	_steam.emitting = false
	_handle = handle("Shut the valve", Vector3(size + 0.1, size + 0.1, 0.2), at, _on_used)
	_show()
	_near()
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_near)
	add_child(timer)


func capture() -> Variant:
	return shut


func restore(state: Variant) -> void:
	shut = bool(state)
	_show()


func _near() -> void:
	var heard := PlantKit.is_near(self, 9.0)
	if heard != _hum.playing:
		_hum.playing = heard


func _show() -> void:
	_handle.prompt = "Open the valve" if shut else "Shut the valve"
	_hum.pitch_scale = 0.62 if shut else 1.0


func _on_used(_player: Player) -> void:
	if _turning:
		return
	_turning = true
	shut = not shut
	sound("plant_valve", at, -6.0, 0.8)
	var tween := create_tween()
	tween.tween_property(_wheel, "rotation:z", -TAU * 0.75 if shut else 0.0, 1.1).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_hum, "pitch_scale", 0.62 if shut else 1.0, 1.1)
	await tween.finished
	sound("plant_hiss", at, -9.0, 0.9 if shut else 1.2)
	_steam.emitting = true
	_show()
	_turning = false
	await get_tree().create_timer(1.1, false).timeout
	_steam.emitting = false
