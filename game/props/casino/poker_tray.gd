class_name CasinoPokerTray
extends Prop
## A dealer's practice tray. Sixty chips lie in a heap until they are stacked by color, and
## then until somebody tips them out again.

const CHIPS := 60
const COLUMNS := 5
const TOP := 0.94

var stacked := false

var _chips: MultiMeshInstance3D
var _from: Array[Transform3D] = []
var _to: Array[Transform3D] = []
var _heap: Array[Transform3D] = []
var _rack: Array[Transform3D] = []
var _handle: Interactable
var _busy := false


func _ready() -> void:
	rounded(Vector3(0.36, 0.03, 0.2), 0.01, Vector3(0.16, TOP + 0.015, -0.04), "walnut")
	for i: int in COLUMNS:
		box(Vector3(0.05, 0.002, 0.17), Vector3(0.036 + i * 0.062, TOP + 0.031, -0.04), "casino_felt_green")
	var dice := RandomNumberGenerator.new()
	dice.seed = 62
	_chips = MultiMeshInstance3D.new()
	_chips.multimesh = MultiMesh.new()
	_chips.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_chips.multimesh.use_colors = true
	_chips.multimesh.mesh = HotelChipStack._build()
	_chips.multimesh.instance_count = CHIPS
	_chips.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_chips)
	for i: int in CHIPS:
		var way := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * 0.12
		var tilt := Basis(Vector3(way.y, 0, -way.x).normalized(), dice.randf_range(0.0, 0.45))
		_heap.append(Transform3D(tilt * Basis(Vector3.UP, dice.randf() * TAU), Vector3(-0.22 + way.x, TOP + 0.004 + maxf(0.13 - way.length(), 0.0) * 0.4 * dice.randf(), way.y)))
		var column := i % COLUMNS
		_rack.append(Transform3D(Basis(Vector3.UP, i * 1.7), Vector3(0.036 + column * 0.062, TOP + 0.032 + (i / COLUMNS) * HotelChipStack.HIGH, -0.04)))
		_chips.multimesh.set_instance_color(i, ([Color("1a1a20"), Color("1d6b45"), Color("a8242c"), Color("e6dcc0"), Color("d98a2c")] as Array[Color])[column])
	_from = _heap
	_to = _heap
	_lay(1.0)
	_handle = handle("Stack the chips", Vector3(0.75, 0.16, 0.34), Vector3(-0.02, TOP + 0.08, 0), func(_player: Player) -> void: toggle())
	remember()


func toggle() -> void:
	if _busy:
		return
	_busy = true
	_from = _rack if stacked else _heap
	stacked = not stacked
	_to = _rack if stacked else _heap
	sound("casino_poker_stack" if stacked else "casino_poker_spill", Vector3(0, TOP, 0), -5.0)
	var move := create_tween()
	move.tween_method(_lay, 0.0, 1.0, 1.7 if stacked else 0.7)
	await move.finished
	_busy = false
	_handle.prompt = "Tip them out" if stacked else "Stack the chips"
	if stacked:
		Captions.say(self, "Sixty chips, five colors, no thumbs.", 2.5)


func capture() -> Dictionary:
	return {"stacked": stacked}


func restore(state: Dictionary) -> void:
	stacked = bool(state.get("stacked", false))
	_from = _rack if stacked else _heap
	_to = _from
	_lay(1.0)
	_handle.prompt = "Tip them out" if stacked else "Stack the chips"


## One chip after another flies, as the whole goes from 0 to 1.
func _lay(part: float) -> void:
	for i: int in CHIPS:
		var own := smoothstep(0.0, 1.0, clampf(part * 1.6 - 0.6 * i / CHIPS, 0.0, 1.0))
		var at := _from[i].interpolate_with(_to[i], own)
		at.origin.y += sin(own * PI) * 0.07
		_chips.multimesh.set_instance_transform(i, at)
