class_name LullBoothTurntable
extends Prop
## The machine that plays back what was cut, through the big speaker in its cabinet. It
## takes any disc from the rack or the shelves of masters.

const GROUP := &"lull_booth_turntable"
const PLATTER := Vector3(-0.06, 0.8, 0.0)
const TOP := 0.02
const ARM := Vector3(0.2, 0.862, -0.17)
const ARM_LONG := 0.285
const TURNS := 78.0 / 60.0

var disc: Dictionary = {}
var playing := false

var _wanted := -1 # The disc a save says lies here.
var _speed := 0.0
var _down := 0.0 # 1 while the needle is in the groove.
var _platter: Node3D
var _on: Node3D
var _arm: Node3D
var _put: Interactable
var _take: Interactable
var _start: Interactable
var _player: LullBoothPlayback
var _look := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_platter = pivot(PLATTER)
	lathe([Vector2(0.16, 0), Vector2(0.162, 0.004), Vector2(0.16, 0.016), Vector2(0, 0.016)], Vector3.ZERO, "#8f959a r0.32 m0.9", _platter)
	cylinder(0.153, 0.004, Vector3(0, 0.018, 0), "#1b2745 r0.95", _platter)
	cylinder(0.0036, 0.016, Vector3(0, 0.027, 0), "#c9c8c4 r0.25 m1", _platter)
	_arm = pivot(ARM)
	tube([Vector3(0, 0, -0.03), Vector3(0, 0, 0.17), Vector3(-0.006, 0, 0.22), Vector3(0, -0.006, 0.255)], 0.006, "#c9c8c4 r0.25 m1", _arm)
	cylinder(0.018, 0.04, Vector3(0, 0, -0.045), "#17130f r0.24", _arm).rotation.x = PI / 2.0
	rounded(Vector3(0.03, 0.02, 0.05), 0.006, Vector3(0, -0.012, 0.268), "#17130f r0.24", _arm)
	box(Vector3(0.0014, 0.014, 0.0014), Vector3(0, -0.028, ARM_LONG), "#c9c8c4 r0.2 m1", _arm)
	_player = LullBoothPlayback.new()
	_player.position = Vector3(0, 0.45, 0.3)
	add_child(_player)
	_player.ended.connect(func() -> void: stop())
	_put = handle("", Vector3(0.4, 0.14, 0.4), PLATTER + Vector3(0, 0.07, 0), _put_on)
	_take = handle("Take the record off", Vector3(0.32, 0.05, 0.32), PLATTER + Vector3(0, 0.035, 0), take_off)
	_start = handle("", Vector3(0.09, 0.11, 0.26), ARM + Vector3(0.01, 0, 0.06), func(_by: Player) -> void:
		if playing:
			stop()
		else:
			start())
	_offer()
	FloorManager.when_complete(func() -> void:
		if _wanted >= 0 and disc.is_empty():
			_mount(LullBooth.find(self, _wanted)))


func start() -> void:
	if disc.is_empty() or playing:
		return
	playing = true
	sound("jazz_booth_needle", PLATTER, -8.0)
	_player.setup(disc, true)
	_player.play()
	var name_ := String(disc.title)
	Captions.say(self, "“%s”" % name_ if not name_.is_empty() else "No title. No number. It is warm.", 3.0)
	fact("jazz_booth_played")
	_offer()


func stop() -> void:
	if not playing:
		return
	playing = false
	_player.stop()
	sound("jazz_booth_needle", PLATTER, -14.0, 1.2)
	if bool(disc.get("extra", false)):
		Captions.say(self, "Eight players in the band. Count them again.", 4.0)
	_offer()


func take_off(player: Player) -> void:
	if disc.is_empty():
		return
	stop()
	var gone := disc
	_mount({})
	Hands.of(player).take(LullBooth.held(self, gone))


func _put_on(player: Player) -> void:
	var held := LullBooth.of_held(Hands.of(player).item)
	if held.is_empty():
		return
	Hands.of(player).discard()
	if not disc.is_empty():
		take_off(player)
	_mount(held)
	sound("jazz_booth_blank", PLATTER, -10.0)
	start()


func _mount(new_disc: Dictionary) -> void:
	disc = new_disc
	if _on != null:
		_on.queue_free()
		_on = null
	if not disc.is_empty():
		_on = LullBooth.model(self, disc)
		_on.position.y = TOP
		_platter.add_child(_on)
		Blocks.light_from_probes(_on)
	_offer()


func _offer() -> void:
	var held := LullBooth.of_held(Hands.carried(self))
	_allow(_put, not held.is_empty())
	_allow(_take, held.is_empty() and not disc.is_empty())
	_allow(_start, held.is_empty() and not disc.is_empty())
	if not held.is_empty():
		var name_ := String(held.title)
		_put.prompt = "Play " + ("“%s”" % name_ if not name_.is_empty() else "the disc with no label")
	_start.prompt = "Lift the needle" if playing else "Set the needle down"


func _allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		_offer()
	_speed = move_toward(_speed, 1.0 if playing else 0.0, delta)
	_down = move_toward(_down, 1.0 if playing else 0.0, delta * 1.6)
	if _speed <= 0.0 and _down <= 0.0:
		return
	_platter.rotation.y = wrapf(_platter.rotation.y - TAU * TURNS * _speed * delta, 0.0, TAU)
	var radius := lerpf(LullBooth.CUT.x, LullBooth.CUT.y, _player.share())
	_arm.rotation.y = lerp_angle(0.0, _over(radius), smoothstep(0.0, 0.7, _down))
	_arm.rotation.x = -0.05 * (1.0 - smoothstep(0.7, 1.0, _down))


## The arm's turn that puts the needle this far from the middle.
func _over(radius: float) -> float:
	var way := Vector2(PLATTER.x - ARM.x, PLATTER.z - ARM.z)
	var apart := way.length()
	var angle := acos(clampf((ARM_LONG * ARM_LONG + apart * apart - radius * radius) / (2.0 * ARM_LONG * apart), -1.0, 1.0))
	return PI / 2.0 - (way.angle() - angle)


func capture() -> Variant:
	return int(disc.id) if not disc.is_empty() else -1


func restore(state: Variant) -> void:
	_wanted = int(state)
	_mount(LullBooth.find(self, _wanted) if _wanted >= 0 else {})
