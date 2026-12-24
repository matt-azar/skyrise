class_name CasinoBackSorter
extends Prop
## A machine that sorts a hopper of mixed chips by color, one at a time and very fast.

const COUNT := 96
const EVERY := 0.07 # Seconds between chips
const TRIP := 1.0
const HOPPER := Vector3(-0.26, 0.49, 0.0)
const DISC := Vector3(-0.08, 0.1, 0.02)
const TUBES := 0.12 # The first one's x

var sorted_ := false

var _chips: MultiMeshInstance3D
var _color: Array[int] = []
var _slot: Array[int] = []
var _disc: Node3D
var _motor: AudioStreamPlayer3D
var _handle: Interactable
var _clock := -1.0


func _ready() -> void:
	remember()
	var art := BowlingAssembly.new()
	art.lathe([Vector2(0.03, 0), Vector2(0.105, 0.1), Vector2(0.11, 0.16), Vector2(0.104, 0.16), Vector2(0.098, 0.1), Vector2(0.026, 0.005)], HOPPER - Vector3(0, 0.07, 0), "#d9a441 r0.35 m0.6", Vector3.ZERO, 20)
	art.tube([HOPPER + Vector3(0, -0.06, 0), HOPPER + Vector3(0.02, -0.2, 0.0), DISC + Vector3(-0.08, 0.07, 0)], 0.026, "#c9ccd0 r0.3 m0.9", 12)
	art.lathe([Vector2(0.16, 0), Vector2(0.165, 0.02), Vector2(0.155, 0.02)], DISC - Vector3(0, 0.02, 0), "#d9a441 r0.35 m0.6", Vector3.ZERO, 28)
	for i: int in 4:
		art.lathe([Vector2(0.027, 0), Vector2(0.029, 0.014), Vector2(0.025, 0.014)], Vector3(TUBES + i * 0.066, 0.07, -0.06), "#d9a441 r0.35 m0.6", Vector3.ZERO, 14)
	art.text("SORTER", 0.028, Vector3(0.22, 0.036, 0.2015), "#12595c r0.6", "sign")
	part(art.build(), Vector3.ZERO)
	for i: int in 4:
		cylinder(0.026, 0.15, Vector3(TUBES + i * 0.066, 0.145, -0.06), "#d8ecf4 r0.05 a0.2")
	_disc = pivot(DISC)
	cylinder(0.15, 0.008, Vector3.ZERO, "#3a4a4c r0.4 m0.5", _disc)
	for i: int in 8:
		cylinder(0.024, 0.002, Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0)) * 0.11 + Vector3(0, 0.0045, 0), "#17130f r0.6", _disc)
	cylinder(0.03, 0.02, Vector3(0, 0.01, 0), "pent_brass", _disc)
	var stack := HotelChipStack.new() # For its chip.
	_chips = MultiMeshInstance3D.new()
	_chips.multimesh = MultiMesh.new()
	_chips.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_chips.multimesh.use_colors = true
	_chips.multimesh.mesh = stack.multimesh.mesh
	_chips.multimesh.instance_count = COUNT
	_chips.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	stack.free()
	add_child(_chips)
	var luck := RandomNumberGenerator.new()
	luck.seed = 62
	var piles := [0, 0, 0, 0]
	for i: int in COUNT:
		var pick := luck.randi_range(0, 3)
		while piles[pick] >= 30:
			pick = (pick + 1) % 4
		_color.append(pick)
		_slot.append(piles[pick])
		piles[pick] += 1
		_chips.multimesh.set_instance_color(i, HotelChipStack.COLORS[pick])
	_motor = loop("loop_casino_back_sorter", DISC, -10.0)
	_handle = handle("", Vector3(0.74, 0.6, 0.42), Vector3(0, 0.3, 0), func(_player: Player) -> void: run())
	set_process(false)
	_rest()


func capture() -> Variant:
	return {"sorted": sorted_ or _clock >= 0.0}


func restore(state: Variant) -> void:
	_clock = -1.0
	sorted_ = bool(state.get("sorted", false))
	_rest()


func run() -> void:
	if _clock >= 0.0:
		return
	_clock = 0.0
	if sorted_:
		sound("hotel_chips", HOPPER, -4.0)
	else:
		sound("breaker", DISC, -10.0, 1.3)
		_motor.play()
	_handle.prompt = "Wait for it"
	set_process(true)


func _process(delta: float) -> void:
	_clock += delta
	if sorted_: # Tipped back in all at once
		var part_ := smoothstep(0.0, 1.0, _clock / 0.9)
		for i: int in COUNT:
			_put(i, _home(i).lerp(_heap(i), part_) + Vector3.UP * sin(part_ * PI) * 0.12)
		if _clock >= 0.9:
			_done(false)
		return
	_disc.rotation.y -= delta * 6.0
	for i: int in COUNT:
		var u := (_clock - i * EVERY) / TRIP
		if u > 0.0 and u < 1.4:
			_put(i, _path(i, minf(u, 1.0)))
	if _clock > COUNT * EVERY + TRIP + 0.2:
		_motor.stop()
		Captions.say(self, "Ninety-six chips in %d seconds. Lena could do it in five." % roundi(COUNT * EVERY), 4.0)
		_done(true)


func _done(now: bool) -> void:
	_clock = -1.0
	sorted_ = now
	set_process(false)
	_rest()


## Down the chute, half way round the disc and over to its own tube.
func _path(i: int, u: float) -> Vector3:
	if u < 0.25:
		return HOPPER.lerp(DISC + Vector3(-0.11, 0.012, 0), u / 0.25)
	if u < 0.65:
		var turn := lerpf(-PI / 2.0, PI / 2.0, (u - 0.25) / 0.4)
		return DISC + Vector3(sin(turn) * 0.11, 0.012, cos(turn) * 0.11)
	var over := Vector3(_home(i).x, 0.235, -0.06)
	if u < 0.88:
		var v := (u - 0.65) / 0.23
		return (DISC + Vector3(0.11, 0.012, 0)).lerp(over, v) + Vector3.UP * sin(v * PI) * 0.05
	return over.lerp(_home(i), (u - 0.88) / 0.12)


func _home(i: int) -> Vector3:
	return Vector3(TUBES + _color[i] * 0.066, 0.074 + _slot[i] * HotelChipStack.HIGH, -0.06)


func _heap(i: int) -> Vector3:
	var turn := i * 2.4
	var out := 0.075 * sqrt(float(i % 12) / 12.0)
	return HOPPER + Vector3(cos(turn) * out, 0.02 + (COUNT - i) / 12 * 0.009, sin(turn) * out)


func _put(i: int, at: Vector3) -> void:
	_chips.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.3), at))


func _rest() -> void:
	for i: int in COUNT:
		_put(i, _home(i) if sorted_ else _heap(i))
	_handle.prompt = "Tip the chips back in" if sorted_ else "Run the chip sorter"
