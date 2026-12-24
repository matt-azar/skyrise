class_name MobyChapelModelShip
extends Prop
## The whaler hung from the ceiling, as in seamen's churches. The origin is where she
## hangs from. She can be set swinging from the gallery, turns when the bell is rung,
## and in the sermon's storm she pitches as if she were in it.

const SCENE := "res://art/models/moby_chapel/ship.glb"

@export var drop := 2.95
@export var heading := 90.0
## Where the hand reaches her from, beside her.
@export var side := Vector3(0, 0, 0.35)

var _hung: Node3D
var _ship: Node3D
var _swing := Vector3.ZERO # Radians: pitch, turn, roll.
var _speed := Vector3.ZERO
var _time := 0.0
var _pushes := 0


func _ready() -> void:
	_hung = pivot(Vector3.ZERO)
	_ship = pivot(Vector3(0, -drop, 0), _hung)
	var model := (load(SCENE) as PackedScene).instantiate() as Node3D
	model.rotation.y = deg_to_rad(heading)
	_ship.add_child(model)
	Blocks.light_from_probes(model)
	var along := Basis(Vector3.UP, deg_to_rad(heading))
	for end: float in [-0.42, 0.42]:
		tube([Vector3.ZERO, along * Vector3(0, -drop + 1.02, end * 0.16)] , 0.0035, "#26282a r0.6 m0.6", _hung)
		tube([along * Vector3(0, 1.02, end * 0.16), along * Vector3(0.0, 0.16, end)], 0.0028, "#8f7a55 r0.95", _ship)
	handle("Set her sailing", Vector3(1.9, 0.9, 0.6), Vector3(0, 0.42, 0) + side, _push, _ship)
	set_process(false)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var service := MobyChapelService.of(self)
	if service != null:
		service.gusted.connect(func() -> void: _knock(Vector3(0.12, 0.05, 0.2) * service.storm))
		service.changed.connect(set_process.bind(true))
	var pequod := Pequod.of(self)
	if pequod != null:
		pequod.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"rang" and about.get("bell", "") == "chapel":
				_knock(Vector3(0.0, 0.16, 0.05)))


func _push(player: Player) -> void:
	_pushes += 1
	var from := to_local(player.global_position)
	_knock(Vector3(0.25, 0.7 * signf(from.x + 0.01), 0.35 * signf(from.z)))
	sound("moby_chapel_chain", Vector3(0, -1.0, 0), -8.0)
	if _pushes == 1:
		Captions.say(self, "Every rope is there. Somebody who could not sleep has tied them all.")


func _knock(by: Vector3) -> void:
	_speed += by
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	var service := MobyChapelService.of(self)
	var sea := 0.0
	if service != null and service.is_on() and service.is_visited():
		sea = smoothstep(0.4, 1.0, service.storm)
	_speed -= (_swing * Vector3(5.0, 0.35, 6.0) + _speed * Vector3(0.45, 0.28, 0.4)) * delta
	_swing += _speed * delta
	var toss := Vector3(sin(_time * 1.9) * 0.13 + sin(_time * 3.1) * 0.04, sin(_time * 0.7) * 0.12, sin(_time * 1.35 + 1.0) * 0.15) * sea
	var turn := _swing + toss
	_hung.rotation = Vector3(turn.z * 0.25, 0, turn.x * 0.12)
	_ship.rotation = Vector3(turn.z, turn.y, turn.x)
	if sea <= 0.0 and _speed.length() < 0.004 and _swing.length() < 0.004 and (service == null or not service.is_on()):
		set_process(false)
