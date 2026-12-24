class_name HotelBallLightBoard
extends Prop
## The lighting board behind the stage: four levers for the ballroom's lights.
## The last one is marked COMPANY, and does something else.

const CHANNELS: Array[String] = ["chandeliers", "footlights", "mirror ball", "company"]

var levels: Array[float] = [0.75, 0.6, 0.0, 0.0]

var _levers: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _at := 0
var _station: PropStation


func _ready() -> void:
	remember()
	for i: int in CHANNELS.size():
		var x := -0.36 + i * 0.24
		var lever := pivot(Vector3(x, 1.2, 0.13))
		tube([Vector3.ZERO, Vector3(0, 0, 0.17)], 0.011, "hotel_brass", lever)
		rounded(Vector3(0.07, 0.035, 0.035), 0.015, Vector3(0, 0, 0.19), ["#7a1c22 r0.3", "#7a1c22 r0.3", "#7a1c22 r0.3", "#141418 r0.3"][i], lever)
		_levers.append(lever)
		words(CHANNELS[i].to_upper(), 0.024, Vector3(x, 0.93, 0.128), Color("e6c98a"), "deco")
		_lamps.append(ball(0.014, Vector3(x, 1.5, 0.13), "#ffb040"))
	_station = station("Use the lighting board", "[A] [D]  Choose a lever      [W] [S]  Raise and lower", Vector3(1.0, 0.75, 0.24), Vector3(0, 1.2, 0.26), Vector3(0, 1.5, 1.15), Vector3(0, 1.2, 0))
	_station.began.connect(func() -> void:
		set_process(true)
		_show())
	_station.finished.connect(func() -> void:
		set_process(false)
		_show())
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := 1 if event.is_action_pressed(&"right") else -1 if event.is_action_pressed(&"left") else 0
		if step != 0:
			_at = posmod(_at + step, CHANNELS.size())
			sound("click", _levers[_at].position, -16.0)
			_show())
	set_process(false)
	FloorManager.when_complete(_apply_all)


func capture() -> Variant:
	return levels


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), 3):
		levels[i] = float(state[i])
	FloorManager.when_complete(_apply_all)


func set_level(which: int, amount: float) -> void:
	levels[which] = clampf(amount, 0.0, 1.0)
	_apply(which)


func _process(delta: float) -> void:
	var push := -_station.stick().y
	if absf(push) < 0.2:
		return
	var before := levels[_at]
	set_level(_at, before + push * delta * 0.7)
	if floori(before * 10.0) != floori(levels[_at] * 10.0):
		sound("hotel_dimmer", _levers[_at].position, -16.0, 0.8 + levels[_at] * 0.4)


func _apply_all() -> void:
	for i: int in CHANNELS.size():
		_apply(i)


func _apply(which: int) -> void:
	if not is_inside_tree():
		return
	if which == 3:
		get_tree().call_group(HotelBallGramophone.GROUP, &"set_company", levels[3])
		if levels[3] > 0.95 and _station.in_use():
			Captions.say(self, "Nothing changes that you can see.")
	else:
		for light: Node in get_tree().get_nodes_in_group(HotelBallDimmed.GROUP):
			if light.get(&"channel") == CHANNELS[which]:
				light.call(&"dim", levels[which])
	_show()


func _show() -> void:
	for i: int in CHANNELS.size():
		_levers[i].rotation.x = lerpf(0.75, -0.75, levels[i])
		var chosen := _station.in_use() and i == _at
		_lamps[i].material_override = Blocks.material("#ffe08a g4" if chosen else "#ffb040 g1.2" if levels[i] > 0.02 else "#4a3820 r0.4")
