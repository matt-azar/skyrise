class_name CasinoPitBirdcage
extends Prop
## Chuck-a-luck: three big dice in a wire cage that turns over. Bet on a number and count how
## many of the three show it. The odds are poor and always were.

const TOP := 0.902
const CAGE := Vector3(0, TOP + 0.36, -0.2)
const DIE := 1.9 # Times the size of a craps die.
const MOST := 25

var bet := 0 # The number, or 0.
var amount := 5
var turning := false
var showing: Array[int] = [1, 3, 5]

var _station: PropStation
var _lena: CasinoPitHouse
var _cage: Node3D
var _dice: Array[MeshInstance3D] = []
var _stack: HotelChipStack
var _frame: CasinoPitFrame
var _cells: Dictionary = {}


func _ready() -> void:
	remember()
	_cells = CasinoPitHouse.layout("birdcage")
	part(CasinoPitHouse.cloth("birdcage", Vector2(0.96, 0.3)), Vector3(0, TOP, 0.13))
	_cage = pivot(CAGE)
	for i: int in 14: # Waisted, like an hourglass
		var a := TAU * i / 14.0
		var way := Vector3(cos(a), 0, sin(a))
		tube([way * 0.115 + Vector3.DOWN * 0.2, way * 0.11 + Vector3.DOWN * 0.1, way * 0.06, way * 0.11 + Vector3.UP * 0.1, way * 0.115 + Vector3.UP * 0.2], 0.0022, "pent_brass", _cage)
	for y: float in [-0.206, 0.2]:
		cylinder(0.125, 0.012, Vector3(0, y, 0), "walnut", _cage)
	for i: int in 3:
		var die := part(CasinoPitDice.mesh("ivory" if i == 1 else "red"), Vector3.ZERO, _cage)
		die.scale = Vector3.ONE * DIE
		_dice.append(die)
	_lay()
	_frame = CasinoPitFrame.new()
	_frame.position = Vector3(0, TOP, 0.13)
	add_child(_frame)
	_stack = HotelChipStack.new()
	add_child(_stack)
	_lena = CasinoPitHouse.at(self, Vector3(0.38, TOP + 0.1, -0.2))
	_station = station("Play chuck-a-luck", "", Vector3(1.0, 0.5, 0.5), Vector3(0, TOP + 0.2, 0.02), Vector3(0, 1.66, 0.72), Vector3(0, TOP + 0.17, -0.05))
	_station.field_of_view = 52.0
	_station.began.connect(func() -> void:
		Casino.stake(self)
		_say())
	_station.finished.connect(func() -> void:
		bet = 0
		_show())
	_station.pressed.connect(_on_pressed)


func capture() -> Variant:
	return {"showing": showing}


func restore(state: Variant) -> void:
	showing.assign(((state as Dictionary).get("showing", showing) as Array).map(func(n: Variant) -> int: return clampi(int(n), 1, 6)))
	_lay()


func _on_pressed(event: InputEvent) -> void:
	if turning:
		return
	var picked := Captions.picked(event)
	if picked >= 0 and picked < 6:
		bet = picked + 1
		sound("hotel_chips", Vector3(0, TOP, 0.13), -10.0)
		_say()
	elif event.is_action_pressed(&"right", true):
		amount = mini(amount + 5, MOST)
		_say()
	elif event.is_action_pressed(&"left", true):
		amount = maxi(amount - 5, 5)
		_say()
	elif event.is_action_pressed(&"fire"):
		turn()


func turn() -> void:
	if turning:
		return
	if bet == 0:
		Captions.say(self, "Pick a number first, 1 to 6.", 2.5)
		return
	amount = clampi(amount, 5, maxi(mini(MOST, Casino.chips(self)), 5))
	turning = true
	sound("casino_pit_cage", CAGE, -4.0)
	var over := create_tween()
	var tumble := func(share: float) -> void:
		_cage.rotation.x = share * TAU * 1.5
		var down := _cage.basis.inverse() * Vector3.DOWN
		for i: int in 3:
			var home := down * (0.17 - 0.12 * sin(share * TAU * 1.5) ** 2) + Vector3(cos(i * 2.1 + share * 9.0), 0, sin(i * 2.1 + share * 9.0)) * 0.05
			_dice[i].position = home
			_dice[i].basis = Basis.from_euler(Vector3(share * 23.0 + i, share * 17.0, i)).scaled(Vector3.ONE * DIE)
	over.tween_method(tumble, 0.0, 1.0, CasinoPitHouse.paced(self, 1.3)).set_trans(Tween.TRANS_SINE)
	await over.finished
	settle([randi_range(1, 6), randi_range(1, 6), randi_range(1, 6)] as Array[int])


func settle(shown: Array[int]) -> void:
	showing = shown
	_lay()
	var same := showing.count(bet)
	var change := amount * same if same > 0 else -amount
	Casino.pay(self, change)
	sound("hotel_chips", Vector3(0, TOP, 0.1), -8.0)
	_lena.call_out([] as Array[String], "%d, %d and %d.   %+d" % [showing[0], showing[1], showing[2], change], 4.0)
	CasinoPitHouse.count(self, "cages")
	turning = false
	if _station.in_use():
		Casino.stake(self)
	_say()


## The dice at rest on whichever end is down.
func _lay() -> void:
	_cage.rotation.x = 0.0
	for i: int in 3:
		var a := i * TAU / 3.0 + 0.5
		_dice[i].position = Vector3(cos(a) * 0.052, -0.2 + CasinoPitDice.SIZE * DIE / 2.0, sin(a) * 0.052)
		_dice[i].basis = (Basis(Vector3.UP, i * 1.3) * CasinoPitDice.showing(showing[i])).scaled(Vector3.ONE * DIE)


func _say() -> void:
	_show()
	if _station.in_use():
		_station.say_hint("[1] to [6]  Pick a number     [A] [D]  Bet %d of %d     [Space]  Turn the cage" % [amount, Casino.chips(self)])


func _show() -> void:
	_stack.show_amount(amount if bet > 0 else 0)
	if bet == 0:
		_frame.outline([] as Array[Rect2])
		return
	var r: Array = _cells[str(bet)]
	_frame.outline([Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])] as Array[Rect2])
	_stack.position = Vector3((r[0] + r[2]) / 2.0, TOP + 0.001, 0.13 + r[3] - 0.03)
