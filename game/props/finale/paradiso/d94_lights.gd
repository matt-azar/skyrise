class_name D94Lights
extends Prop
## Peter, James and John, who ask about faith, hope and love: three lights on lilies of gold. The one
## that somebody reaches for goes round them three times, as Peter does round Beatrice in canto 24, and
## asks. After all three a fourth comes, who is Adam, and then the sky turns red with Peter.

const ANGLES: Array[float] = [76.0, 101.0, 126.0] ## Round the ring from the south, positive to the east.
const COLORS: Array[String] = ["#fff2d8", "#9cf0a4", "#ff8a78"]
const OUT := 12.86
const HIGH := 1.44
const LINES := [[24, 52, 53], [25, 46, 47], [26, 49, 51]] # The canto, and the first and last line of it.
const ADAM := [26, 80, 81]
const RED := [27, 28, 30]
const SECONDS := 7.0

## Which of them have asked.
var asked: Array[bool] = [false, false, false]

var _souls: FinaleSouls
var _busy := false
var _handles: Array[Interactable] = []


static func place(i: int) -> Vector3:
	var a := deg_to_rad(ANGLES[i])
	return Vector3(sin(a) * OUT, HIGH, cos(a) * OUT)


func _ready() -> void:
	remember()
	var heaven := D94Heaven.of(self)
	var metal := heaven.gold(0.0)
	var places: Array[Vector3] = []
	for i: int in 3:
		var at := place(i)
		var stand := pivot(Vector3(at.x, 0, at.z))
		stand.rotation.y = deg_to_rad(ANGLES[i])
		heaven.piece("sconce", metal, stand)
		var solid := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.14
		shape.height = 1.3
		solid.shape = shape
		solid.position = Vector3(at.x, 0.65, at.z)
		add_child(solid)
		places.append(at)
		_handles.append(handle("Reach for the light", Vector3.ONE * 0.55, at, func(someone: Player) -> void: _ask(i, someone)))
	places.append(Vector3(0, 7, 0)) # Adam, who comes later.
	_souls = FinaleSouls.crowd(places, Color.WHITE, 0.46, 24)
	_souls.roam(Vector3.ZERO, 24.0)
	_souls.value(&"drift", 0.03)
	_souls.value(&"rays", 0.45)
	_souls.value(&"energy", 1.5)
	for i: int in 3:
		_souls.tint(i, Color(COLORS[i]))
	_souls.tint(3, Color("#ffe8b0"), 1.0 if _all_asked() else 0.0)
	_souls.put(3, _adam())
	add_child(_souls)


func capture() -> Dictionary:
	return {"asked": asked}


func restore(state: Dictionary) -> void:
	asked.assign(state.get("asked", asked))
	if _souls != null:
		_souls.tint(3, Color("#ffe8b0"), 1.0 if _all_asked() else 0.0)


func _all_asked() -> bool:
	return asked.all(func(one: bool) -> bool: return one)


func _adam() -> Vector3:
	return place(1) + Vector3.UP * 1.15


func _ask(i: int, someone: Player) -> void:
	if _busy:
		return
	_busy = true
	for one: Interactable in _handles:
		one.enabled = false
	sound("d94_light", place(i), -6.0, [1.0, 1.189, 1.335][i])
	var from := place(i)
	var words_shown := false
	var spent := 0.0
	while spent < SECONDS:
		await get_tree().process_frame
		if not is_instance_valid(someone):
			return
		spent += get_process_delta_time()
		var t := clampf(spent / SECONDS, 0.0, 1.0)
		var eye := to_local(someone.camera.global_position)
		var a := deg_to_rad(ANGLES[i]) + smoothstep(0.0, 1.0, t) * TAU * 3.0
		var ring := eye + Vector3(sin(a), 0.05 + 0.18 * sin(a * 2.0), cos(a)) * 1.25
		var off := smoothstep(0.0, 0.16, t) * smoothstep(1.0, 0.84, t)
		_souls.put(i, from.lerp(ring, off))
		if t > 0.3 and not words_shown:
			words_shown = true
			_read(LINES[i])
	_souls.put(i, from)
	var before := _all_asked()
	asked[i] = true
	if _all_asked() and not before:
		await get_tree().create_timer(1.5).timeout
		_read(ADAM)
		sound("d94_light", _adam(), -5.0, 0.75)
		create_tween().tween_method(func(t: float) -> void: _souls.tint(3, Color("#ffe8b0"), t), 0.0, 1.0, 2.5)
		await get_tree().create_timer(6.5).timeout
		_read(RED)
		D94Heaven.of(self).blush()
		var turn := create_tween()
		turn.tween_method(func(t: float) -> void: _souls.tint(0, Color(COLORS[0]).lerp(Color("#ff3a24"), t)), 0.0, 1.0, 2.0)
		turn.tween_interval(5.0)
		turn.tween_method(func(t: float) -> void: _souls.tint(0, Color(COLORS[0]).lerp(Color("#ff3a24"), t)), 1.0, 0.0, 4.0)
	_busy = false
	for one: Interactable in _handles:
		one.enabled = true


## Lines of the poem along the bottom of the screen.
func _read(where: Array) -> void:
	var canto := FinalePoem.lines("paradiso", where[0])
	Captions.say(self, "\n".join(canto.slice(int(where[1]) - 1, int(where[2]))), 6.0)
