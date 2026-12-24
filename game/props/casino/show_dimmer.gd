class_name CasinoShowDimmer
extends Prop
## The dimmer board: four long handles for the footlights, the staircase, the beams and the
## lamps on the tables. The operator stands at +Z.

const NAMES: Array[String] = ["FOOTLIGHTS", "STAIRCASE", "BEAMS", "TABLES"]

var tables := 0.0

var _handles: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _at := 0
var _station: PropStation


func _ready() -> void:
	remember()
	for i: int in 4:
		var x := -0.36 + i * 0.24
		var arm := pivot(Vector3(x, 1.2, 0.14))
		tube([Vector3.ZERO, Vector3(0, 0, 0.2)], 0.012, "chrome", arm)
		rounded(Vector3(0.09, 0.035, 0.035), 0.015, Vector3(0, 0, 0.21), "#c8452f r0.35", arm)
		_handles.append(arm)
		words(NAMES[i], 0.03, Vector3(x, 0.9, 0.146), Color("ffe2a4"), "sign")
		_lamps.append(ball(0.016, Vector3(x, 1.5, 0.145), "#4a3820 r0.4"))
	_station = station("Use the dimmer board", "[A] [D]  Choose a handle      [W] [S]  Bring it up or down", Vector3(1.0, 0.8, 0.25), Vector3(0, 1.2, 0.26), Vector3(0.0, 1.6, 1.2), Vector3(0, 1.2, 0))
	_station.began.connect(func() -> void:
		set_process(true)
		_show())
	_station.finished.connect(func() -> void:
		set_process(false)
		_show())
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := 1 if event.is_action_pressed(&"right") else -1 if event.is_action_pressed(&"left") else 0
		if step != 0:
			_at = posmod(_at + step, 4)
			sound("click", _handles[_at].position, -14.0)
			_show())
	set_process(false)
	FloorManager.when_complete(_show)


func capture() -> Dictionary:
	return {"tables": tables}


func restore(state: Dictionary) -> void:
	tables = float(state.get("tables", 0.0))


func level(which: int) -> float:
	var stage := CasinoShowStage.of(self)
	return tables if which == 3 else stage.levels[which] if stage != null else 1.0


func set_level(which: int, amount: float) -> void:
	var to := clampf(amount, 0.0, 1.0)
	var stage := CasinoShowStage.of(self)
	if which < 3:
		stage.levels[which] = to
		stage.set_process(true)
	else:
		tables = to
		if not stage.is_on():
			var all := get_tree().get_nodes_in_group(&"casino_show_tables")
			for i: int in all.size():
				all[i].call(&"show_lamp", i < roundi(to * all.size()))
	_show()


func _process(delta: float) -> void:
	var push := -_station.stick().y
	if absf(push) < 0.2:
		return
	var before := level(_at)
	set_level(_at, before + push * delta * 0.7)
	if floori(before * 10.0) != floori(level(_at) * 10.0):
		sound("tv_dimmer", _handles[_at].position, -20.0, 0.9 + level(_at) * 0.4)


func _show() -> void:
	for i: int in 4:
		_handles[i].rotation.x = lerpf(0.8, -0.8, level(i))
		var chosen := _station.in_use() and i == _at
		_lamps[i].material_override = Blocks.material("#4fe3e0 g3" if chosen else "#ffb040 g1.4" if level(i) > 0.02 else "#4a3820 r0.4")
