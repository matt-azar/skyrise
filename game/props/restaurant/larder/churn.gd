class_name RestLarderChurn
extends Prop
## The sorbet churn: a can in a wooden bucket of ice and salt, with a crank on top. Pour
## in a flavor, pack it with ice and salt, and turn. It gets heavier as it sets, until it
## will not turn any more. An even hand makes it smooth.

const FLAVORS: Array[String] = ["pear", "lemon", "cassis", "absinthe"]
const JUICE: Dictionary[String, String] = {"pear": "#d9cf8a r0.1 a0.75", "lemon": "#efd95a r0.1 a0.75", "cassis": "#5a1238 r0.1 a0.88", "absinthe": "#8fc060 r0.1 a0.75"}
const TOP := Vector3(0, 0.79, 0.04) ## Where the crank stands on the bucket.
const TURNS := 17.0
const SCOOPS := 6

var flavor := ""
var iced := false
var salted := false
var frozen := 0.0
var rough := 0.0 ## Ice crystals, from stopping.
var scoops := 0

var _hand := Vector2(0, 0.6)
var _push := Vector2.ZERO
var _speed := 0.0
var _angle := 0.0
var _station: PropStation
var _crank: Node3D
var _gear: Node3D
var _lid: Node3D
var _mound: Node3D
var _ice: MeshInstance3D
var _salt: MeshInstance3D
var _grind: AudioStreamPlayer3D
var _scoop: Interactable
var _jugs: Dictionary[String, Node3D] = {}


func _ready() -> void:
	remember()
	_lid = pivot(TOP)
	lathe([Vector2(0, -0.012), Vector2(0.098, -0.012), Vector2(0.1, 0.004), Vector2(0.06, 0.016), Vector2(0, 0.018)], Vector3.ZERO, "#a9adae r0.3 m0.85", _lid)
	rounded(Vector3(0.4, 0.022, 0.05), 0.006, Vector3(0, 0.035, 0), "#1e1f21 r0.55 m0.5", _lid)
	cylinder(0.016, 0.06, Vector3(0, 0.05, 0), "#1e1f21 r0.55 m0.5", _lid)
	_gear = pivot(Vector3(0, 0.058, 0), _lid)
	cylinder(0.038, 0.012, Vector3.ZERO, "#b08a45 r0.34 m0.85", _gear)
	for i: int in 14:
		box(Vector3(0.007, 0.012, 0.009), Vector3(sin(i * TAU / 14.0) * 0.041, 0, cos(i * TAU / 14.0) * 0.041), "#b08a45 r0.34 m0.85", _gear).rotation.y = i * TAU / 14.0
	_crank = pivot(Vector3(0, 0.074, 0), _lid)
	tube([Vector3(0, -0.01, 0), Vector3(0, 0.012, 0), Vector3(0.03, 0.02, 0), Vector3(0.15, 0.02, 0), Vector3(0.165, 0.028, 0), Vector3(0.165, 0.045, 0)], 0.008, "#1e1f21 r0.55 m0.5", _crank)
	lathe([Vector2(0, 0), Vector2(0.013, 0), Vector2(0.018, 0.025), Vector2(0.013, 0.06), Vector2(0.016, 0.07), Vector2(0, 0.078)], Vector3(0.165, 0.042, 0), "rest_wood_loose", _crank)
	await FloorManager.breathe(self)
	_ice = _heap(0.126, 0.166, 34, 0.026, Vector3(0, 0.752, 0.04), "#dcecf2")
	_salt = _heap(0.126, 0.16, 90, 0.007, Vector3(0, 0.768, 0.04), "#f4f1ea")
	_mound = pivot(TOP + Vector3(0, -0.035, 0))
	await FloorManager.breathe(self)
	for i: int in FLAVORS.size():
		_build_jug(i)
	_grind = loop("loop_restaurant_larder_churn", TOP, -12.0, 9.0)
	_station = station("Turn the crank", "Move the mouse in circles, or hold Space.     [Q]  Step back", Vector3(0.42, 0.2, 0.42), TOP + Vector3(0, 0.08, 0), TOP + Vector3(0, 0.62, 0.52), TOP)
	_station.field_of_view = 50.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	_scoop = handle("Take a scoop", Vector3(0.36, 0.18, 0.36), TOP + Vector3(0, 0.06, 0), _take)
	handle("Pack it with ice", Vector3(0.3, 0.3, 0.3), Vector3(-0.52, 0.62, 0.04), func(_player: Player) -> void: add_ice())
	handle("Add a scoop of salt", Vector3(0.26, 0.3, 0.26), Vector3(0.52, 0.6, 0.04), func(_player: Player) -> void: add_salt())
	_show()
	set_process(false)
	Blocks.light_from_probes(self)


func _build_jug(i: int) -> void:
	var id := FLAVORS[i]
	var jug := pivot(Vector3(-0.48 + i * 0.32, 1.122, -0.13))
	lathe([Vector2(0, 0.004), Vector2(0.044, 0.004), Vector2(0.05, 0.03), Vector2(0.047, 0.1), Vector2(0, 0.102)], Vector3.ZERO, JUICE[id], jug)
	lathe([Vector2(0, 0), Vector2(0.046, 0), Vector2(0.054, 0.03), Vector2(0.05, 0.11), Vector2(0.03, 0.17), Vector2(0.036, 0.2), Vector2(0.034, 0.2), Vector2(0.028, 0.17)], Vector3.ZERO, "#dcebe4 r0.05 a0.25", jug)
	tube([Vector3(0.036, 0.185, 0), Vector3(0.075, 0.18, 0), Vector3(0.082, 0.12, 0), Vector3(0.052, 0.06, 0)], 0.006, "#cfe0da r0.05 a0.6", jug)
	var card := box(Vector3(0.11, 0.045, 0.003), Vector3(0, -0.055, 0.15), "#efe6cf r0.8", jug)
	card.rotation.x = -0.05
	words(id, 0.026, Vector3(0, -0.055, 0.153), Color("23404a"), "hand", jug)
	handle("Pour in the " + id, Vector3(0.16, 0.26, 0.16), Vector3(0, 0.08, 0.02), func(_player: Player) -> void: pour(id), jug)
	_jugs[id] = jug


## Lumps in a ring round the can.
func _heap(from: float, to: float, count: int, size: float, at: Vector3, color: String) -> MeshInstance3D:
	var mold := RestLarderMold.new()
	var chance := RandomNumberGenerator.new()
	chance.seed = count
	for i: int in count:
		var a := chance.randf() * TAU
		var r := chance.randf_range(from, to)
		mold.add(Shapes.sphere(Vector3.ONE * size * 1.3, null, 4), Transform3D(Basis.from_euler(Vector3(a, i, r * 40.0)), Vector3(cos(a) * r, chance.randf() * 0.012, sin(a) * r)), Color(color).darkened(chance.randf() * 0.12))
	return part(mold.mesh(RestLarderMold.paint(0.15)), at)


# --- Filling it


func pour(id: String) -> void:
	if not flavor.is_empty():
		Captions.say(self, "There is %s in it already." % flavor if frozen < 1.0 else "Finish the %s first. There are %d scoops left." % [flavor, scoops])
		return
	flavor = id
	frozen = 0.0
	rough = 0.0
	scoops = 0
	var jug := _jugs[id]
	var home := jug.position
	var tween := create_tween()
	tween.tween_property(jug, "position", home + Vector3(0, 0.08, 0.1), 0.2)
	tween.tween_property(jug, "rotation:x", 1.1, 0.25)
	tween.tween_callback(func() -> void: sound("hotel_pour", TOP, -8.0))
	tween.tween_interval(0.8)
	tween.tween_property(jug, "rotation:x", 0.0, 0.25)
	tween.tween_property(jug, "position", home, 0.2)
	_show()


func add_ice() -> void:
	if iced:
		Captions.say(self, "It is packed to the brim.")
		return
	iced = true
	sound("restaurant_larder_ice", TOP, -4.0)
	_show()


func add_salt() -> void:
	if not iced:
		Captions.say(self, "Ice first. Salt has nothing to say to an empty bucket.")
		return
	if salted:
		Captions.say(self, "That is enough salt. It is colder than the sea already.")
		return
	salted = true
	sound("restaurant_larder_salt", TOP, -8.0)
	_show()


func _missing() -> String:
	return "Pour something in first. The jugs are on the shelf." if flavor.is_empty() else "It needs ice round the can." if not iced else "Salt on the ice, or it will never set." if not salted else ""


# --- Turning it


func _start() -> void:
	if not _missing().is_empty():
		Captions.say(self, _missing())
		_station.leave.call_deferred()
		return
	_push = Vector2.ZERO
	_hand = Vector2(sin(_angle), cos(_angle)) * 0.8
	set_process(true)


func _stop() -> void:
	set_process(false)
	_speed = 0.0
	_grind.stop()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_push += (event as InputEventMouseMotion).relative * 0.009
	elif event.is_action_pressed(&"extra"):
		_station.leave()


func _process(delta: float) -> void:
	_hand = (_hand + _push).limit_length(1.0)
	_push = Vector2.ZERO
	var stick := _station.stick()
	if stick.length() > 0.3:
		_hand = stick
	var pull := 0.0
	if _hand.length() > 0.25: # The hand leads and the crank follows, one way only.
		pull = maxf(sin(angle_difference(_angle, atan2(_hand.x, _hand.y))), 0.0) * _hand.length()
	if _station.is_held():
		pull = 0.75
	turn(pull, delta)


## Pulls on the crank, 0 to 1.
func turn(pull: float, delta: float) -> void:
	if frozen >= 1.0 or not _missing().is_empty():
		return
	var heavy := 1.0 + 3.6 * frozen * frozen
	_speed += (pull * 46.0 / heavy - _speed * 3.6) * delta
	_speed = maxf(_speed, 0.0)
	_angle = wrapf(_angle + _speed * delta, -PI, PI)
	_crank.rotation.y = _angle - PI / 2.0 # The arm points along +X, and angles count from +Z.
	_gear.rotation.y = -_angle
	frozen = minf(frozen + _speed * delta / (TURNS * TAU), 1.0)
	if _speed < 0.8 and frozen > 0.05: # Standing still grows crystals.
		rough = minf(rough + delta * 0.05, 1.0)
	if _speed > 0.4:
		if not _grind.playing:
			_grind.play()
		_grind.pitch_scale = clampf(0.55 + _speed * 0.06, 0.5, 1.5)
	elif _grind.playing:
		_grind.stop()
	if frozen >= 1.0:
		_ready_to_scoop()


func _ready_to_scoop() -> void:
	scoops = SCOOPS
	_grind.stop()
	sound("restaurant_larder_ping", TOP, -10.0, 0.6)
	Captions.say(self, "It will not turn any more. It is ready." + (" A little icy, from all the resting." if rough > 0.4 else ""))
	_station.leave()
	_show(true)


func _take(player: Player) -> void:
	if scoops <= 0:
		return
	scoops -= 1
	var id := flavor
	var made := scoop_of(id, 1.0 - rough)
	sound("restaurant_larder_scoop", TOP, -8.0)
	if scoops <= 0: # Washed out, ready for the next.
		flavor = ""
		frozen = 0.0
		rough = 0.0
		iced = false
		salted = false
	_show()
	Hands.of(player).take(made)


static func scoop_of(id: String, smooth: float) -> Held:
	var held := Held.new("scoop:" + id, "Scoop of %s sorbet" % id, Vector3(0.07, 0.07, 0.2))
	held.data = {"flavor": id, "quality": smooth}
	held.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.2, -0.26, -0.5))
	var spoon := MeshInstance3D.new()
	spoon.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.02, 0.004), Vector2(0.032, 0.02), Vector2(0.03, 0.021), Vector2(0.018, 0.007), Vector2(0, 0.004)]), Blocks.material("#c9c8c2 r0.22 m0.95"), 18)
	held.add_child(spoon)
	var bar := MeshInstance3D.new()
	bar.mesh = Shapes.tube(PackedVector3Array([Vector3(0, 0.018, 0.03), Vector3(0, 0.03, 0.09), Vector3(0, 0.028, 0.17)]), 0.007, Blocks.material("#c9c8c2 r0.22 m0.95"))
	held.add_child(bar)
	var food := preload("res://game/props/restaurant/larder/dish_sorbet.gd")
	food.scoop(held, id, Vector3(0, 0.026, 0), 0.027)
	held.verb = "Eat"
	held.on_use = func(player: Player) -> void:
		Sounds.play(held, "bite", Vector3.ZERO, -10.0)
		Captions.say(held, food.taste({"flavor": id, "quality": 1.0}))
		Hands.of(player).discard()
	return held


func _show(lifting := false) -> void:
	_ice.visible = iced
	_salt.visible = salted
	var ready := frozen >= 1.0 and scoops > 0
	for old: Node in _mound.get_children():
		old.queue_free()
	if ready:
		var food := preload("res://game/props/restaurant/larder/dish_sorbet.gd")
		var heap := food.scoop(_mound, flavor, Vector3(0, -0.03 + 0.012 * scoops, 0), 0.088)
		heap.scale.y = 0.55
	var open := Vector3(0.0, 0.03, -0.19)
	var where := TOP + open if ready else TOP
	var lean := -1.25 if ready else 0.0
	if lifting:
		var tween := create_tween()
		tween.tween_property(_lid, "position", TOP + Vector3(0, 0.16, 0), 0.4)
		tween.tween_property(_lid, "position", where, 0.4)
		tween.parallel().tween_property(_lid, "rotation:x", lean, 0.4)
	else:
		_lid.position = where
		_lid.rotation.x = lean
	_scoop.enabled = ready
	_scoop.collision_layer = Interactable.LAYER if ready else 0
	_scoop.prompt = "Take a scoop of %s sorbet" % flavor
	_station.enabled = not ready
	_station.collision_layer = 0 if ready else Interactable.LAYER


func capture() -> Dictionary:
	return {"flavor": flavor, "ice": iced, "salt": salted, "frozen": frozen, "rough": rough, "scoops": scoops}


func restore(state: Dictionary) -> void:
	flavor = String(state.get("flavor", ""))
	if not FLAVORS.has(flavor):
		flavor = ""
	iced = bool(state.get("ice", false))
	salted = bool(state.get("salt", false))
	frozen = float(state.get("frozen", 0.0)) if not flavor.is_empty() else 0.0
	rough = float(state.get("rough", 0.0))
	scoops = int(state.get("scoops", 0))
	if frozen >= 1.0 and scoops <= 0:
		scoops = SCOOPS
	_show()
