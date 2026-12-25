extends PenthouseTerraceProp
## A stand with squared paper on it, for folding paper planes and throwing them
## off the building. The origin is on the ground; the city is toward +Z.

## Name, trim speed in m/s, glide ratio, how hard it is thrown, and how it wanders.
const FOLDS: Array[Array] = [["Dart", 9.0, 7.0, 13.0, 0.5], ["Glider", 6.5, 10.5, 7.5, 1.0], ["Stunt plane", 5.5, 6.0, 15.0, 1.6]]
const GRAVITY := 9.8
const EYE := Vector3(0, 1.72, 0.35)
const HASTE := 6.0
const TO_BEAT := 1640

enum State { AIMING, FLYING }

var best := 0
var thrown := 0

var _state := State.AIMING
var _station: PropStation
var _card: Label3D
var _plane: Node3D
var _fold := 0
var _aim := Vector2.ZERO # Radians across and up.
var _pull := 0.0
var _chasing := false
var _speed := 0.0
var _climb := 0.0
var _heading := 0.0
var _roll := 0.0
var _crooked := 0.0
var _at := Vector3.ZERO # Of the plane, in the world.
var _from := Vector3.ZERO
var _clock := 0.0
var _chase_at := Vector3.ZERO
var _seen_from := Transform3D.IDENTITY


func _ready() -> void:
	remember()
	var sheet := words("BEST\n%d m" % TO_BEAT, 0.017, Vector3(-0.17, 1.1125, 0.14), Color("2a2622"), "hand")
	sheet.rotation = Vector3(-PI / 2.0 + 0.0, PI, 0)
	_card = words("", 0.017, Vector3(0.17, 1.1125, 0.14), Color("2a2622"), "hand")
	_card.rotation = Vector3(-PI / 2.0, PI, 0)
	_station = station("Fold a paper plane", "", Vector3(0.56, 0.3, 0.42), Vector3(0, 1.16, 0), EYE, EYE + Vector3(0, -0.05, 1))
	_station.began.connect(_new_plane)
	_station.finished.connect(_on_finished)
	_station.pressed.connect(_on_pressed)
	_write_card()


func capture() -> Variant:
	return {"best": best, "thrown": thrown}


func restore(state: Variant) -> void:
	best = int(state.best)
	thrown = int(state.thrown)
	_write_card()


func _write_card() -> void:
	_card.text = "you\n%s" % ("%d m" % best if best > 0 else "")


func _new_plane() -> void:
	PenthouseRoofs.prepare()
	if is_instance_valid(_plane): # The last one is still on its way. Let it go.
		_plane.queue_free()
	_plane = pivot(Vector3.ZERO)
	part(paper_plane(_fold), Vector3.ZERO, _plane)
	_state = State.AIMING
	_chasing = false
	_pull = 0.0
	sound("page", EYE, -8.0, 1.2)
	_describe()


func _on_finished() -> void:
	if _state == State.AIMING and is_instance_valid(_plane):
		_plane.queue_free()


func _describe() -> void:
	if _state == State.AIMING:
		_station.say_hint("%s      [Q]  Fold it another way   [W] [A] [S] [D]  Aim   [Space]  Hold, then let go" % FOLDS[_fold][0])
	else:
		_station.say_hint("[Q]  %s   [A] [D]  Lean   [Space]  Hold to hurry   [E]  Another one" % ("Watch from here" if _chasing else "Follow it"))


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _state == State.AIMING:
		_aim += (event as InputEventMouseMotion).screen_relative * -Player.MOUSE_RADIANS * Settings.mouse_sensitivity
	elif event.is_action_pressed(&"extra"):
		if _state == State.AIMING:
			_fold = (_fold + 1) % FOLDS.size()
			_new_plane()
		else:
			_chasing = not _chasing
			_describe()
	elif _state == State.FLYING and (event is InputEventKey) and event.is_action_pressed(&"interact"):
		_new_plane()


func _process(delta: float) -> void:
	if not is_instance_valid(_plane):
		return
	_clock += delta
	if _state == State.AIMING:
		_take_aim(delta)
		return
	var hurry := _station.in_use() and _station.is_held() and not Input.is_physical_key_pressed(KEY_E)
	var left := delta * (HASTE if hurry else 1.0)
	while left > 0.0 and _state == State.FLYING:
		_fly(minf(left, 0.02))
		left -= 0.02
	if _state == State.FLYING:
		_show_plane()


func _take_aim(delta: float) -> void:
	var stick := _station.stick()
	_aim += Vector2(-stick.x, -stick.y) * delta * 0.8
	_aim = _aim.clamp(Vector2(-1.1, -0.5), Vector2(1.1, 0.6))
	var look := global_basis * Basis.from_euler(Vector3(_aim.y, PI + _aim.x, 0))
	var eye := Transform3D(look, to_global(EYE))
	_station.aim(eye)
	var held := eye * Transform3D(Basis.IDENTITY, Vector3(0.13, -0.1 + sin(_clock * 1.6) * 0.004, -0.42 + _pull * 0.16))
	_plane.global_transform = held
	if _station.is_held():
		_pull = move_toward(_pull, 1.0, delta * 1.3)
	elif _pull > 0.05:
		_throw(eye)
	else:
		_pull = 0.0


func _throw(eye: Transform3D) -> void:
	_state = State.FLYING
	thrown += 1
	_speed = float(FOLDS[_fold][3]) * lerpf(0.45, 1.0, _pull)
	var way := -eye.basis.z
	_climb = asin(way.y)
	_heading = atan2(way.x, way.z)
	_roll = 0.0
	_crooked = randf_range(-0.09, 0.09) * float(FOLDS[_fold][4])
	_at = _plane.global_position
	_from = _at
	_chase_at = eye.origin
	_seen_from = eye
	sound("penthouse_terrace_throw", EYE, -6.0)
	fact("terrace_planes")
	_describe()


## A glider that always turns toward the speed it is folded for. Too fast, it
## climbs or loops; too slow, it dips and picks up again.
func _fly(step: float) -> void:
	var trim: float = FOLDS[_fold][1]
	var lift := _speed * _speed / (trim * trim) * GRAVITY
	var drag := lift / float(FOLDS[_fold][2])
	var gust := sin(_clock * 0.23) + 0.6 * sin(_clock * 0.61 + 2.0)
	_speed = maxf(_speed + (-GRAVITY * sin(_climb) - drag) * step, 0.6)
	_climb += (lift * cos(_roll) - GRAVITY * cos(_climb)) / _speed * step
	_climb = lerpf(_climb, -1.0 / float(FOLDS[_fold][2]), 0.5 * step) if absf(_climb) < 1.2 else _climb
	var lean := _station.stick().x if _station.in_use() else 0.0
	_roll = lerpf(_roll, lean * 0.6 + _crooked + gust * 0.03, 1.5 * step)
	_heading -= sin(_roll) * GRAVITY / maxf(_speed, 2.0) * step * 0.55
	var way := Vector3(sin(_heading) * cos(_climb), sin(_climb), cos(_heading) * cos(_climb))
	_at += (way * _speed + Vector3(0.5, 0.0, 0.8) * (1.0 + 0.4 * gust)) * step
	if _climb > PI:
		_climb -= TAU
	var here := to_local(_at)
	if here.z < -0.5 and here.y < 4.0 and here.y > -200.0: # Round and back to the building.
		_land("against our own window")
		return
	var place := PenthouseRoofs.landed(_at)
	if not place.is_empty():
		_land(place)


func _show_plane() -> void:
	var way := Vector3(sin(_heading) * cos(_climb), sin(_climb), cos(_heading) * cos(_climb))
	var up := Vector3(-sin(_heading) * sin(_climb), cos(_climb), -cos(_heading) * sin(_climb)).rotated(way, _roll * 1.4)
	var away := _at.distance_to(_seen_from.origin)
	# Seen from the terrace it never shrinks to nothing.
	var size := 1.0 if _chasing else clampf(away / 9.0, 1.0, 16.0)
	_plane.global_transform = Transform3D(Basis.looking_at(way, up).scaled(Vector3.ONE * size), _at)
	if not _station.in_use():
		return
	var flat := Vector3(sin(_heading), 0, cos(_heading))
	var delta := get_process_delta_time()
	if _chasing:
		_chase_at = _chase_at.lerp(_at - flat * 0.95 + Vector3.UP * 0.3, 1.0 - exp(-7.0 * delta)) if _chase_at.distance_to(_at) < 6.0 else _at - flat * 0.95 + Vector3.UP * 0.3
		var look := (_at + flat * 1.4 - _chase_at).normalized()
		_seen_from = _seen_from.interpolate_with(Transform3D(Basis.looking_at(look), _chase_at), 1.0)
		_station.aim(_seen_from)
	else:
		var eye := to_global(EYE)
		var goal := Basis.looking_at((_at - eye).normalized())
		_seen_from = Transform3D(_seen_from.basis.orthonormalized().slerp(goal, 1.0 - exp(-4.0 * delta)), eye)
		_station.aim(_seen_from)


func _land(place: String) -> void:
	_state = State.AIMING
	var far := roundi(Vector2(_at.x - _from.x, _at.z - _from.z).length())
	var words_for_it := "%d meters, %s." % [far, place]
	if far > best:
		words_for_it += " Your best yet." if far <= TO_BEAT or best > TO_BEAT else " That beats the distance on the card."
		best = far
		_write_card()
	Captions.say(self, words_for_it, 4.5)
	if _station.in_use():
		_new_plane()
	else:
		_plane.queue_free()


func is_flying() -> bool:
	return _state == State.FLYING


## A sheet folded down the middle, nose toward -Z like a camera.
static func paper_plane(fold: int) -> ArrayMesh:
	var long: float = [0.15, 0.115, 0.125][fold]
	var span: float = [0.055, 0.095, 0.075][fold]
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.93, 0.91, 0.85)
	paper.emission_enabled = true # Pale enough to follow against the dark streets.
	paper.emission = Color(0.42, 0.45, 0.5)
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.roughness = 0.9
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paper)
	var nose := Vector3(0, 0.0, -long)
	var tail := Vector3(0, 0.0, long * 0.8)
	var keel := Vector3(0, -0.026, long * 0.8)
	for side: float in [-1.0, 1.0]:
		var tip := Vector3(side * span, 0.014, long * 0.8)
		var shoulder := Vector3(side * span * (0.2 if fold == 0 else 0.75), 0.008, -long * (0.45 if fold == 0 else 0.25))
		for face: Array in [[nose, shoulder, tail], [shoulder, tip, tail], [nose, tail, keel]]:
			var normal: Vector3 = ((face[1] as Vector3) - face[0]).cross((face[2] as Vector3) - face[0]).normalized()
			for corner: Vector3 in face:
				tool.set_normal(normal if normal.y > 0.0 or absf(normal.y) < 0.2 else -normal)
				tool.add_vertex(corner)
		if fold == 1: # A fin, folded up at each wing tip.
			for corner: Vector3 in [tip, tip + Vector3(0, 0.02, 0), tip + Vector3(0, 0, -0.05)]:
				tool.set_normal(Vector3(side, 0, 0))
				tool.add_vertex(corner)
	return tool.commit()
