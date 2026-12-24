class_name HauntedSleepBed
extends HauntedSleep
## A bed to lie in. The covers can be turned down or drawn up. The origin is on
## the floor in the middle, with the pillows toward -Z. The frame is data.

const LONG := 1.98

@export var width := 1.7
## Height of the mattress.
@export var top := 0.68
@export var cover := "haunted_velvet_plum"
@export var turned_down := false

var up := 1.0 ## How far the covers are drawn up, from 0 to 1.

var _spread: Node3D
var _fold: Node3D
var _covers: Interactable
var _seats: Array[Seat] = []
var _tween: Tween


func _ready() -> void:
	remember()
	_spread = pivot(Vector3(0, top + 0.012, LONG / 2.0 - 0.02))
	var sheet := part(draped(Vector2(width, 1.0), 0.36, 0.0, 0.007, cloth(cover), width, 40), Vector3(0, 0.012, -0.5), _spread)
	sheet.name = "Spread"
	var foot := part(draped(Vector2(width, 0.12), 0.36, 0.3, 0.007, cloth(cover), 3.0, 36), Vector3(0, top + 0.022, LONG / 2.0 - 0.07))
	foot.name = "Foot"
	_fold = pivot(Vector3.ZERO)
	part(draped(Vector2(width + 0.02, 0.24), 0.2, 0.0, 0.005, cloth(LINEN), 5.0, 24), Vector3(0, top + 0.036, 0), _fold)
	var pillows: Array[float] = [0.0]
	if width > 1.5:
		pillows = [-1.0, 1.0]
	for side: float in pillows:
		var pillow := part(HauntedShapes.sphere(Vector3(0.66, 0.2, 0.42), Blocks.material(LINEN), 22), Vector3(side * width * 0.24, top + 0.07, -LONG / 2.0 + 0.27))
		pillow.rotation = Vector3(0.22, side * 0.08, 0)
	_covers = handle("", Vector3(width + 0.06, 0.16, 1.1), Vector3(0, top + 0.02, 0.4), func(_player: Player) -> void:
		draw_up(0.62 if up > 0.8 else 1.0)
		sound("hotel_sheets", Vector3(0, top, 0), -8.0, 0.92))
	for half: float in pillows:
		var side := half * width / 4.0
		var seat := Seat.new()
		seat.name = "Pillow%d" % (_seats.size() + 1)
		seat.prompt = "Lie down"
		seat.position = Vector3(side, top - 0.42, -LONG / 2.0 + 0.34)
		seat.size = Vector3(width / pillows.size(), top + 0.26, 1.0)
		add_child(seat)
		seat.used.connect(func(player: Player) -> void:
			allow(_covers, false)
			(func() -> void: player.pitch = 0.05).call_deferred()
			set_process(true)
			_on_lie_down(player))
		_seats.append(seat)
	draw_up(0.62 if turned_down else 1.0, 0.0)
	set_process(false)


func capture() -> Variant:
	return up


func restore(state: Variant) -> void:
	draw_up(float(state), 0.0)


func is_lain_in() -> bool:
	return _seats.any(func(seat: Seat) -> bool: return seat.sitter != null)


func draw_up(goal: float, seconds := 0.8) -> void:
	_covers.prompt = "Turn down the bed" if goal > 0.8 else "Draw up the covers"
	if _tween != null:
		_tween.kill()
	if seconds <= 0.0:
		_set_up(goal)
		return
	_tween = create_tween()
	_tween.tween_method(_set_up, up, goal, seconds).set_trans(Tween.TRANS_SINE)


func _set_up(now: float) -> void:
	up = now
	var long := maxf(now * (LONG - 0.5), 0.05)
	_spread.scale.z = long
	_fold.position.z = LONG / 2.0 - 0.02 - long
	_fold.visible = now > 0.15


## Runs only while somebody lies here.
func _process(delta: float) -> void:
	if is_lain_in():
		_lying(delta)
		return
	set_process(false)
	allow(_covers, true)
	_on_rise()


func _on_lie_down(_player: Player) -> void:
	pass


func _lying(_delta: float) -> void:
	pass


func _on_rise() -> void:
	pass
