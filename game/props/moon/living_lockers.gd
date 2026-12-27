extends Prop
## Seven lockers in the bunk room. Each opens. The case is in the data.

const WIDE := 0.46
var _open: Array[bool] = []
var _doors: Array[Node3D] = []
var _uses: Array[Interactable] = []
var _things: Array[Node3D] = [] # What hangs and stands in each, drawn only while its door is open.


func _ready() -> void:
	for i: int in 7:
		var x := (3 - i) * WIDE
		var before := get_child_count()
		_fill(i, x)
		var things := Node3D.new()
		for part: Node in get_children().slice(before):
			if not part is MeshInstance3D:
				part.reparent(things, false)
		add_child(things)
		things.hide()
		_things.append(things)
	MoonLivingKit.Squash.parts(self)
	for i: int in 7:
		var x := (3 - i) * WIDE
		var hinge := pivot(Vector3(x - WIDE / 2.0 + 0.012, 1.02, 0.2))
		rounded(Vector3(WIDE - 0.024, 1.8, 0.02), 0.008, Vector3(WIDE / 2.0 - 0.012, 0, 0), "#8fa392 r0.5", hinge)
		for slot: int in 4:
			box(Vector3(0.22, 0.008, 0.002), Vector3(WIDE / 2.0 - 0.012, 0.76 - slot * 0.024, 0.0105), "#2a2d2e r0.8", hinge)
		rounded(Vector3(0.022, 0.13, 0.024), 0.008, Vector3(WIDE - 0.07, 0.0, 0.02), "#d2571e r0.4", hinge)
		box(Vector3(0.27, 0.045, 0.002), Vector3(WIDE / 2.0 - 0.012, 0.56, 0.0105), "#e9ebe5 r0.5", hinge)
		words(MoonLivingKit.CREW[i] if i < 6 else "SPARE", 0.026, Vector3(WIDE / 2.0 - 0.012, 0.56, 0.0125), Color("23302a"), "sign", hinge)
		MoonLivingKit.Squash.parts(hinge)
		_doors.append(hinge)
		_open.append(false)
		_uses.append(handle("Open the locker", Vector3(WIDE - 0.03, 1.75, 0.04), Vector3(WIDE / 2.0 - 0.012, 0, 0), func(_player: Player) -> void: _turn(i), hinge))


func _turn(i: int) -> void:
	_open[i] = not _open[i]
	sound("cupboard_open" if _open[i] else "cupboard_close", _doors[i].position, -8.0, 0.8)
	MoonLivingKit.swing(_doors[i], "y", -1.9 if _open[i] else 0.0, 0.55)
	if _open[i]:
		_things[i].show()
	else: # Once the door has shut.
		get_tree().create_timer(0.6).timeout.connect(func() -> void: _things[i].visible = _open[i])
	_uses[i].prompt = "Close the locker" if _open[i] else "Open the locker"


## `what` is a "jacket" or a "liner" (coveralls) of the suit room's models, or a "Dress".
func _garment(x: float, what: String, color: String, z := 0.0) -> void:
	var hung := pivot(Vector3(x, 1.68, z)) # Turned a little, as coats are where there isn't room for them.
	hung.rotation.y = 0.5 if what == "jacket" else 0.22
	if what == "Dress":
		hung.add_child(MoonLivingKit.dyed("moon_locker_things", what, color))
	else:
		MoonSuitsModels.add(self, what, Vector3.ZERO, hung, Color(color)).scale = Vector3(0.62, 1.0, 0.9) if what == "jacket" else Vector3(0.74, 1.0, 1.0)
	tube([Vector3(-0.15, -0.06, 0), Vector3(0, 0.0, 0), Vector3(0, 0.03, 0)], 0.004, "#b4b9bb r0.3 m0.8", hung)


func _shoes(x: float, color: String) -> void:
	MoonSuitsModels.add(self, "shoes", Vector3(x, 0.125, 0.0), pivot(Vector3.ZERO), Color(color))


func _place(what: String, at: Vector3, turn := 0.0) -> void:
	var spot := pivot(at)
	spot.rotation.y = turn
	part(MoonLivingKit.Pieces.of("moon_locker_things", what), Vector3.ZERO, spot)


func _fill(i: int, x: float) -> void:
	cylinder(0.009, WIDE - 0.03, Vector3(x, 1.7, 0), "#b4b9bb r0.3 m0.8").rotation.z = PI / 2.0
	match i:
		0:
			_garment(x, "jacket", "#23303e")
			_shoes(x, "#141414")
		1:
			for y: float in [0.7, 1.18]:
				rounded(Vector3(WIDE - 0.05, 0.015, 0.34), 0.004, Vector3(x, y, 0), "#b4b9bb r0.4 m0.7")
				var way := 1.0 if y > 1.0 else -1.0 # The five begin at their own origin.
				_place("Rocks", Vector3(x - 0.142 * way, y + 0.03, 0.05), 0.0 if way > 0.0 else PI)
				_place("Rocks", Vector3(x + 0.142 * way, y + 0.03, -0.07), PI if way > 0.0 else 0.0)
		2:
			_garment(x, "liner", "#d8dad2")
			_shoes(x, "#5a4030")
		3:
			_garment(x, "Dress", "#c89a34 r0.7")
			_shoes(x, "#6a4a2c")
		4:
			_garment(x, "jacket", "#eceee9", -0.06)
			_garment(x, "jacket", "#6f7a3a", 0.05)
			_shoes(x, "#e9ebe5")
		5:
			_place("GolfBag", Vector3(x, 0.115, 0.02))
			_garment(x, "jacket", "#d2571e", -0.09)
		6: # Spare coveralls and blankets.
			_garment(x, "liner", "#8fa392", -0.05)
			_garment(x, "liner", "#d2571e", 0.05)
			_place("Blankets", Vector3(x, 0.115, 0))
