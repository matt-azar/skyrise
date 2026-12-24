class_name LullFrontHatMirror
extends Prop
## A big mirror in the foyer, with a few hats on pegs for guests who came without. The mirror
## shows the hat being tried, and nobody under it. The origin is on the floor, on the wall.

const GLASS := Vector3(0, 1.62, 0.05)
const HATS: Array[String] = ["fedora/gray/blue", "topper/black/coral", "porkpie/brown/cream", "cloche/green/copper", "boater/straw/navy", "picture/plum/copper"]

var trying := 0
var away: Array[int] = []

var _pegs: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _image: Node3D
var _station: PropStation
var _tween: Tween


func _ready() -> void:
	for i: int in HATS.size():
		var side := -1.0 if i < 3 else 1.0
		var at := Vector3(side * 0.86, 1.95 - (i % 3) * 0.36, 0.0)
		tube([at, at + Vector3(0, 0.0, 0.07), at + Vector3(0, 0.02, 0.09)], 0.007, LullFront.COPPER)
		cylinder(0.03, 0.01, at + Vector3(0, 0, 0.005), LullFront.COPPER).rotation.x = PI / 2.0
		var hat := LullFrontHats.node(HATS[i])
		hat.position = at + Vector3(0, 0.02, 0.055)
		hat.rotation = Vector3(1.25, 0, 0.1 * side)
		add_child(hat)
		_pegs.append(hat)
		_handles.append(handle("", Vector3(0.3, 0.32, 0.18), at + Vector3(0, 0.02, 0.1), func(player: Player) -> void: _use(player, i)))
	_image = pivot(GLASS + Vector3(0, 0.02, 0.012))
	_image.scale = Vector3(1, 1, 0.06) # Flat against the glass, like a reflection.
	_station = station("Try on a hat", "[A] [D]  Another hat      [Space]  Wear it", Vector3(0.9, 1.1, 0.08), GLASS, GLASS + Vector3(0, 0.0, 0.85), GLASS)
	_station.field_of_view = 60.0
	_station.began.connect(func() -> void: _try(0))
	_station.finished.connect(func() -> void:
		_image.hide()
		_show())
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			_try(1)
		elif event.is_action_pressed(&"left"):
			_try(-1)
		elif event.is_action_pressed(&"fire") and _station.is_held() and not away.has(trying):
			var player := _station.player
			_station.leave()
			_use(player, trying)
			Hands.carried(self).on_use.call(player))
	_image.hide()
	_show()


func _try(step: int) -> void:
	if away.size() == HATS.size():
		Captions.say(self, "The hats are all out. The mirror waits.")
		return
	trying = wrapi(trying + step, 0, HATS.size())
	while away.has(trying):
		trying = wrapi(trying + (step if step != 0 else 1), 0, HATS.size())
	for old: Node in _image.get_children():
		old.queue_free()
	var hat := LullFrontHats.node(HATS[trying])
	hat.rotation = Vector3(0.15, 0.0, 0)
	_image.add_child(hat)
	_image.show()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	hat.rotation.y = 0.9 * (1 if step >= 0 else -1)
	_tween.tween_property(hat, "rotation:y", -0.25, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sound("jazz_front_fold", GLASS, -16.0, 1.4)
	Captions.say(self, LullFrontHats.title(HATS[trying]) + ".")
	_show()


func _use(player: Player, i: int) -> void:
	var held := Hands.carried(self)
	if away.has(i):
		if held != null and String(held.data.get("hat", "")) == HATS[i]:
			Hands.of(player).discard()
			away.erase(i)
			sound("jazz_front_fold", _pegs[i].position, -14.0, 1.2)
		else:
			Captions.say(self, "An empty peg.")
	else:
		away.append(i)
		Hands.of(player).take(LullFrontHats.held(HATS[i]))
		sound("jazz_front_fold", _pegs[i].position, -14.0, 1.4)
	_show()


func _show() -> void:
	for i: int in HATS.size():
		_pegs[i].visible = not away.has(i) and not (_station.in_use() and i == trying)
		_handles[i].prompt = "Hang it up" if away.has(i) else "Take the " + String(LullFrontHats.SHAPES[HATS[i].get_slice("/", 0)][2])
