class_name MobyTownCrane
extends Prop
## The wharf's crane, with a cask of oil in a sling. Hoist it, swing it out over the water and lower it.
## The origin is the post's foot. The arm points south at angle 0.

const ARM := 1.75
const HIGH := 2.5
const RAIL := 0.6 # From the post to the rail along the quay, as the plan has it.
const CLEAR := 1.2
const LOWEST := -1.15 # The water.
const SLING := 0.95 # From the hook to the cask's underside.

var station_here: PropStation
var angle := deg_to_rad(-100.0)
## How high the cask's underside is.
var height := 0.0

var _arm: Node3D
var _load: Node3D
var _rope: MeshInstance3D
var _crank: Node3D
var _ratchet: AudioStreamPlayer3D
var _swayed := Vector2.ZERO
var _sway_speed := Vector2.ZERO
var _down := true


func _ready() -> void:
	_arm = pivot(Vector3(0, HIGH, 0))
	var wood := "moby_beam_loose"
	var iron := "#26282a r0.6 m0.6"
	var made := BowlingAssembly.new()
	made.box(Vector3(0.13, 0.15, ARM + 0.3), Vector3(0, 0.06, ARM / 2.0 - 0.05), wood)
	made.box(Vector3(0.1, 0.1, 1.42), Vector3(0, -0.44, 0.56), wood, Vector3(-42, 0, 0))
	made.lathe([Vector2(0.115, -0.1), Vector2(0.125, -0.1), Vector2(0.125, -0.02), Vector2(0.115, -0.02)], Vector3.ZERO, iron)
	made.lathe([Vector2(0.115, -0.98), Vector2(0.125, -0.98), Vector2(0.125, -0.9), Vector2(0.115, -0.9)], Vector3.ZERO, iron)
	made.cylinder(0.07, 0.05, Vector3(0, 0.02, ARM), iron, Vector3(0, 0, 90))
	made.cylinder(0.05, 0.22, Vector3(0, -1.2, -0.17), wood, Vector3(0, 0, 90))
	made.cylinder(0.062, 0.12, Vector3(0, -1.2, -0.17), "#8f7a55 r0.95", Vector3(0, 0, 90))
	made.box(Vector3(0.03, 0.2, 0.12), Vector3(0.12, -1.2, -0.13), iron)
	made.box(Vector3(0.03, 0.2, 0.12), Vector3(-0.12, -1.2, -0.13), iron)
	made.tube([Vector3(0.0, -1.14, -0.17), Vector3(0, 0.08, -0.13), Vector3(0, 0.16, 0), Vector3(0, 0.095, ARM)], 0.012, "#8f7a55 r0.95")
	made.rounded(Vector3(0.12, 0.05, ARM * 0.7), 0.022, Vector3(0, 0.15, ARM * 0.5), "moby_snow_loose")
	part(made.build(), Vector3.ZERO, _arm)
	_crank = pivot(Vector3(0.14, -1.2, -0.17), _arm)
	var handle_mesh := BowlingAssembly.new()
	handle_mesh.box(Vector3(0.015, 0.22, 0.025), Vector3(0.02, 0.1, 0), iron)
	handle_mesh.cylinder(0.014, 0.14, Vector3(0.09, 0.2, 0), "#4a3524 r0.5", Vector3(0, 0, 90))
	part(handle_mesh.build(), Vector3.ZERO, _crank)
	_rope = part(Blocks.cylinder_mesh(Vector3(0.022, 1.0, 0.022), "#8f7a55 r0.95"), Vector3.ZERO, _arm)
	_load = pivot(Vector3.ZERO, _arm)
	var cask := BowlingAssembly.new()
	cask.lathe([Vector2(0, -0.4), Vector2(0.22, -0.4), Vector2(0.26, -0.24), Vector2(0.275, 0), Vector2(0.26, 0.24), Vector2(0.22, 0.4), Vector2(0, 0.4)], Vector3(0, -SLING + 0.275, 0), wood, Vector3(0, 0, 90), 18)
	for x: float in [-0.34, -0.19, 0.19, 0.34]:
		cask.cylinder(0.245 if absf(x) > 0.3 else 0.272, 0.035, Vector3(x, -SLING + 0.275, 0), iron, Vector3(0, 0, 90))
	for x: float in [-0.25, 0.25]:
		cask.tube([Vector3(0, -0.12, 0), Vector3(x, -SLING + 0.5, 0.2), Vector3(x, -SLING + 0.27, 0.285), Vector3(x, -SLING - 0.005, 0), Vector3(x, -SLING + 0.27, -0.285), Vector3(x, -SLING + 0.5, -0.2), Vector3(0, -0.12, 0)], 0.013, "#8f7a55 r0.95")
	cask.tube([Vector3(0, 0.05, 0), Vector3(0, -0.04, 0), Vector3(0.05, -0.1, 0), Vector3(0, -0.15, 0), Vector3(-0.04, -0.12, 0)], 0.013, iron)
	part(cask.build(), Vector3.ZERO, _load)
	_ratchet = loop("loop_moby_town_ratchet", Vector3(0, 1.3, 0), -10.0, 16.0)
	station_here = station("Work the crane", "[W] [S]  Hoist and lower      [A] [D]  Swing      [Esc]  Leave", Vector3(0.5, 0.9, 0.5), Vector3(0, 1.35, 0), Vector3(0.55, 2.0, -2.0), Vector3(-0.25, 0.75, 0.9))
	station_here.field_of_view = 72.0
	station_here.began.connect(func() -> void: set_process(true))
	remember()
	_place()
	set_process(false)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return [angle, height]


func restore(state: Variant) -> void:
	angle = float((state as Array)[0])
	height = float((state as Array)[1])
	_place()


## Where the cask hangs, across and out from the post.
func hangs_at(at: float) -> Vector2:
	return Vector2(sin(at), cos(at)) * ARM


## How low the cask can go there: the wharf's planks, the rail or the water.
func lowest(at: float) -> float:
	var out := hangs_at(at).y
	if out > RAIL + 0.42:
		return LOWEST
	return CLEAR if out > RAIL - 0.42 else 0.0


func _process(delta: float) -> void:
	var stick := station_here.stick()
	var was := height
	if absf(stick.y) > 0.2:
		height = clampf(height - stick.y * 0.55 * delta, lowest(angle), HIGH - SLING - 0.25)
	if absf(stick.x) > 0.2:
		var next := clampf(angle + stick.x * 0.5 * delta, deg_to_rad(-112), deg_to_rad(28))
		if height >= lowest(next) - 0.001:
			_sway_speed.x -= (next - angle) * 1.4
			angle = next
		elif Captions.showing(self).is_empty():
			Captions.say(self, "Hoist it clear of the rail.")
	var hauling := absf(height - was) > 0.0001
	if hauling != _ratchet.playing:
		if hauling:
			_ratchet.play()
		else:
			_ratchet.stop()
	_crank.rotate_x((height - was) * 14.0)
	var on_it := height <= lowest(angle) + 0.002
	if on_it and not _down:
		var wet := lowest(angle) == LOWEST
		sound("moby_town_plunge" if wet else "moby_town_thump", _load.position + Vector3.UP * HIGH, -2.0)
		if wet:
			Captions.say(self, "It floats, being mostly oil.")
	_down = on_it
	_sway_speed += -_swayed * 9.0 * delta
	_sway_speed *= exp(-0.7 * delta)
	_swayed = Vector2.ZERO if on_it and lowest(angle) == 0.0 else _swayed + _sway_speed * delta
	_place()
	if not station_here.in_use() and _swayed.length() < 0.004 and _sway_speed.length() < 0.01:
		_ratchet.stop()
		set_process(false)


func _place() -> void:
	_arm.rotation.y = angle
	var hook := height + SLING - HIGH
	_load.position = Vector3(_swayed.x * -hook, hook, ARM)
	_load.rotation.z = -_swayed.x
	_rope.position = Vector3(_load.position.x / 2.0, hook / 2.0, ARM)
	_rope.scale = Vector3(1, maxf(-hook, 0.01), 1)
	_rope.rotation.z = _swayed.x


## A snowball sets it swinging.
func struck(at: Vector3, speed: Vector3) -> void:
	sound("moby_town_board", to_local(at), -4.0, 0.8)
	_sway_speed.x += signf(speed.x) * 0.5
	set_process(true)
