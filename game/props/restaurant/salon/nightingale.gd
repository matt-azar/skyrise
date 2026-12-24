class_name RestSalonNightingale
extends Prop
## A mechanical nightingale in a gilt cage, which is in the data. Three turns of the key
## and it sings. If its door is left open, it is outside as soon as nobody looks.

const PERCH := Vector3(0, 1.33, 0)
const OUTSIDE := Vector3(0.06, 1.752, 0.05)
const TURNS := 3
const SONG := 15.0
const TICK := 4.0
const BLUE := "#1f6f78 r0.3 m0.5"
const GOLD := "#c79a4e r0.28 m0.9"

var wound := 0
var door_open := false
var outside := false
var singing := false

var _bird: Node3D
var _head: Node3D
var _beak: Node3D
var _tail: Node3D
var _wings: Array[Node3D] = []
var _key: Node3D
var _hinge: Node3D
var _door: Interactable
var _left := 0.0


func _ready() -> void:
	remember()
	_build_bird()
	_key = pivot(Vector3(0, 1.075, 0.2))
	tube([Vector3(0, 0, -0.05), Vector3(0, 0, 0.02)], 0.005, GOLD, _key)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(0, 0, 0.02), Vector3(side * 0.018, 0.014, 0.022), Vector3(side * 0.032, 0, 0.022), Vector3(side * 0.018, -0.014, 0.022), Vector3(0, 0, 0.02)], 0.0035, GOLD, _key)
	handle("Wind the nightingale", Vector3(0.14, 0.1, 0.12), Vector3(0, 1.075, 0.21), _wind)
	_hinge = pivot(Vector3(-0.065, 1.33, 0.186))
	for x: float in [0.0, 0.0433, 0.0866, 0.13]:
		tube([Vector3(x, -0.09, 0), Vector3(x, 0.09, 0)], 0.0022, GOLD, _hinge)
	for y: float in [-0.09, 0.0, 0.09]:
		tube([Vector3(0, y, 0), Vector3(0.13, y, 0)], 0.0026, GOLD, _hinge)
	_door = handle("", Vector3(0.17, 0.2, 0.06), Vector3(0.065, 0, 0.01), func(_player: Player) -> void: open_door(not door_open), _hinge)
	var timer := Timer.new()
	timer.wait_time = TICK
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)
	set_process(false)
	_show()
	Blocks.light_from_probes(self)


func _build_bird() -> void:
	_bird = pivot(PERCH)
	var body := part(Shapes.sphere(Vector3(0.05, 0.055, 0.088), Blocks.material(BLUE), 18), Vector3(0, 0.034, 0), _bird)
	body.rotation.x = -0.45
	var breast := part(Shapes.sphere(Vector3(0.04, 0.042, 0.04), Blocks.material(GOLD), 14), Vector3(0, 0.034, 0.02), _bird)
	breast.rotation.x = -0.45
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.009, 0.0, 0.0), Vector3(side * 0.01, 0.02, -0.002)], 0.0018, GOLD, _bird)
		var wing := pivot(Vector3(side * 0.024, 0.045, 0.006), _bird)
		var feathers := part(Shapes.prism(PackedVector2Array([Vector2(0.014, 0.012), Vector2(0.018, -0.008), Vector2(-0.03, -0.022), Vector2(-0.056, -0.018), Vector2(-0.03, 0.006)]), 0.004, Blocks.material("#154f58 r0.3 m0.5")), Vector3.ZERO, wing)
		feathers.rotation = Vector3(0, -PI / 2.0, 0)
		_wings.append(wing)
	_tail = pivot(Vector3(0, 0.022, -0.036), _bird)
	for i: int in 3:
		var feather := part(Shapes.prism(PackedVector2Array([Vector2(-0.004, 0), Vector2(0.004, 0), Vector2(0.007, 0.05), Vector2(0, 0.058), Vector2(-0.007, 0.05)]), 0.002, Blocks.material("#154f58 r0.3 m0.5")), Vector3.ZERO, _tail)
		feather.rotation = Vector3(-PI / 2.0 - 0.25, (i - 1) * 0.22, 0)
	_head = pivot(Vector3(0, 0.068, 0.022), _bird)
	part(Shapes.sphere(Vector3(0.036, 0.034, 0.038), Blocks.material(BLUE), 16), Vector3.ZERO, _head)
	for side: float in [-1.0, 1.0]:
		ball(0.0042, Vector3(side * 0.0155, 0.005, 0.008), "#a02030 r0.05 g0.3", _head)
	for jaw: float in [1.0, -1.0]:
		var half := pivot(Vector3(0, 0, 0.016), _head)
		var bill := lathe([Vector2(0, 0), Vector2(0.0042, 0), Vector2(0.0008, 0.017), Vector2(0, 0.017)], Vector3(0, jaw * 0.0012, 0), GOLD, half)
		bill.rotation.x = PI / 2.0
		if jaw < 0.0:
			_beak = half


func _wind(_player: Player) -> void:
	if singing:
		Captions.say(self, "It is in the middle of something.")
		return
	wound += 1
	sound("hotel_crank", _key.position, -12.0, 1.6)
	create_tween().tween_property(_key, ^"rotation:z", _key.rotation.z - PI * 1.2, 0.7).set_trans(Tween.TRANS_SINE)
	if wound < TURNS:
		return
	wound = 0
	singing = true
	_left = SONG
	await get_tree().create_timer(0.9, false).timeout
	sound("restaurant_salon_nightingale", _bird.position, -3.0)
	set_process(true)


func open_door(now: bool) -> void:
	door_open = now
	_door.prompt = "Shut the cage" if now else "Open the cage"
	sound("greenhouse_chain", Vector3(0, 1.33, 0.2), -20.0, 1.8)
	create_tween().tween_property(_hinge, ^"rotation:y", -2.0 if now else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	if now and not outside:
		Captions.say(self, "It is clockwork. It isn't going anywhere.")


func _tick() -> void:
	var restaurant := Personne.of(self)
	if restaurant == null or singing or outside == door_open:
		return
	if not restaurant.is_watched(to_global(PERCH)) and not restaurant.is_watched(to_global(OUTSIDE)):
		outside = door_open
		_show()


func _show() -> void:
	_bird.position = OUTSIDE if outside else PERCH
	_bird.rotation.y = 0.9 if outside else -0.35
	_hinge.rotation.y = -2.0 if door_open else 0.0
	_door.prompt = "Shut the cage" if door_open else "Open the cage"


func _process(delta: float) -> void:
	_left -= delta
	var clock := SONG - _left
	if _left <= 0.0:
		singing = false
		_beak.rotation.x = 0.0
		_head.rotation = Vector3.ZERO
		_tail.rotation = Vector3.ZERO
		for wing: Node3D in _wings:
			wing.rotation = Vector3.ZERO
		set_process(false)
		return
	var trill := absf(sin(clock * 17.0)) * (0.5 + 0.5 * signf(sin(clock * 2.6)))
	_beak.rotation.x = 0.42 * trill
	# Clockwork turns in steps.
	_head.rotation = Vector3(-0.25 * trill, 0.6 * signf(sin(clock * 1.1)) * smoothstep(0.0, 0.25, absf(sin(clock * 1.1))), 0)
	_tail.rotation.x = 0.22 * sin(clock * 9.0)
	for i: int in 2:
		_wings[i].rotation.z = (1.0 if i == 0 else -1.0) * -0.55 * maxf(sin(clock * 1.7), 0.0) * absf(sin(clock * 24.0))


func capture() -> Variant:
	return {"wound": wound, "door": door_open, "outside": outside}


func restore(state: Variant) -> void:
	wound = int((state as Dictionary).get("wound", 0)) % TURNS
	door_open = bool((state as Dictionary).get("door", false))
	outside = bool((state as Dictionary).get("outside", false))
	_show()
