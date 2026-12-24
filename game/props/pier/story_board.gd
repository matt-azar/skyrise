extends Prop
## The board in the workshop: a lamp for each ride, lit while it runs or shortly
## after, and a switch for a string of lamps out on the pier. Switches are kept
## in Pier.memory["circuits"] and told as "switched" {"id", "on"}.
##
## Rides may tell "started" and "stopped" {"id"}. A ride that only punches the
## card keeps its lamp for `WARM` seconds.

const WARM := 150.0
const SHORT: Dictionary[String, String] = {"carousel": "CAROUSEL", "wheel": "WHEEL", "coaster": "NOR'EASTER", "airships": "AIRSHIPS", "moon": "MOON", "bumpers": "BUMPERS", "teacups": "TEA PARTY", "slide": "SLIDE", "fun_house": "FUN HOUSE", "striker": "STRIKER"}

var _lamps: Dictionary[String, MeshInstance3D] = {}
var _levers: Dictionary[String, Node3D] = {}
var _until: Dictionary[String, float] = {}
var _now := 0.0


func _ready() -> void:
	var art := BowlingAssembly.new()
	art.text("RIDES", 0.07, Vector3(0, 0.885, 0.0615), "#e2d2aa r0.7", "sign")
	var number := 0
	for id: String in Pier.CARD:
		var at := Vector3(-0.5 + 0.25 * (number % 5), 0.5 if number < 5 else 0.1, 0.06)
		art.text(SHORT[id], 0.036, at + Vector3(0, 0.005, 0.0015), "#e2d2aa r0.7", "sign")
		art.cylinder(0.026, 0.012, at + Vector3(0, 0.27, 0.004), "#a8874a r0.4 m0.8", Vector3(90, 0, 0), 16)
		art.box(Vector3(0.06, 0.1, 0.012), at + Vector3(0, 0.13, 0.004), "#17130f r0.4")
		for y: float in [0.095, 0.165]:
			art.box(Vector3(0.03, 0.012, 0.014), at + Vector3(0, y, 0.012), "#a8874a r0.4 m0.8")
		var glass := ball(0.019, at + Vector3(0, 0.27, 0.012), "#4a2a1c r0.2")
		glass.name = "Lamp " + id
		_lamps[id] = glass
		var lever := pivot(at + Vector3(0, 0.13, 0.016))
		var knife := BowlingAssembly.new()
		knife.box(Vector3(0.012, 0.006, 0.07), Vector3(0, 0, 0.032), "#a8874a r0.35 m0.85")
		knife.ball(Vector3(0.024, 0.024, 0.036), Vector3(0, 0, 0.078), "#17130f r0.35")
		part(knife.build(), Vector3.ZERO, lever)
		_levers[id] = lever
		handle("Switch " + Pier.CARD[id], Vector3(0.13, 0.17, 0.12), at + Vector3(0, 0.13, 0.05), _flip.bind(id)).name = "Switch " + id
		number += 1
	part(art.build(), Vector3.ZERO)
	_show()
	var pier := Pier.of(self)
	if pier != null:
		pier.news.connect(_hear)
		pier.restored.connect(_show)
	var watch := Timer.new()
	watch.wait_time = 1.0
	watch.autostart = true
	watch.timeout.connect(_tick)
	add_child(watch)
	PierStoryModels.fade(self, 14.0)


func is_lit(id: String) -> bool:
	return _until.has(id)


func _hear(what: StringName, about: Dictionary) -> void:
	var id := String(about.get("id", ""))
	if not _lamps.has(id):
		return
	if what == &"started":
		_set_lamp(id, INF)
	elif what == &"ridden" and not is_inf(float(_until.get(id, 0.0))):
		_set_lamp(id, _now + WARM)
	elif what == &"stopped":
		_set_lamp(id, _now + 6.0)


func _set_lamp(id: String, until: float) -> void:
	_until[id] = until
	_lamps[id].material_override = Blocks.material("#ff9a4a r0.3 g3.5")


func _tick() -> void:
	_now += 1.0
	for id: String in _until.keys():
		if _until[id] <= _now:
			_until.erase(id)
			_lamps[id].material_override = Blocks.material("#4a2a1c r0.2")


func _show() -> void:
	for id: String in _levers:
		_levers[id].rotation.x = _lean(id)


func _lean(id: String) -> float:
	return -0.95 if bool(_circuits().get(id, true)) else 0.95


func _circuits() -> Dictionary:
	var pier := Pier.of(self)
	return pier.memory.get_or_add("circuits", {}) if pier != null else {}


func _flip(_player: Player, id: String) -> void:
	var pier := Pier.of(self)
	if pier == null:
		return
	var on := not bool(_circuits().get(id, true))
	_circuits()[id] = on
	sound("pier_story_switch", _levers[id].position, -4.0, randf_range(0.95, 1.05))
	create_tween().tween_property(_levers[id], "rotation:x", _lean(id), 0.12)
	pier.tell(&"switched", {"id": id, "on": on})
