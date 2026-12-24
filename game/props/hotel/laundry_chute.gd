class_name HotelChute
extends Prop
## The laundry chute. In a pantry it is a brass flap to drop things into. In the
## laundry it is the hamper they land in. Nothing dropped in is lost.

const GROUP := &"hotel_hamper"
const MOUTH := Vector3(0, 2.35, 0)
const FALLS_EVERY := 170.0

## True for the hamper at the bottom.
@export var bottom := false

var sheets := 3

var _flap: Node3D
var _tween: Tween
var _heap: Node3D
var _heap_handle: Interactable
var _until_next := 40.0
var _listened := 0


func _ready() -> void:
	if not bottom:
		_flap = pivot(Vector3(0, 1.02, 0.07))
		rounded(Vector3(0.5, 0.44, 0.02), 0.008, Vector3(0, 0.22, 0), "#b8904c r0.4 m0.5", _flap)
		rounded(Vector3(0.2, 0.022, 0.03), 0.008, Vector3(0, 0.38, 0.022), "hotel_gold", _flap)
		words("LINEN", 0.05, Vector3(0, 0.26, 0.0105), Color("3a2612"), "deco", _flap)
		handle("Laundry chute", Vector3(0.52, 0.5, 0.12), Vector3(0, 1.24, 0.08), _drop)
		Blocks.light_from_probes(self)
		return
	add_to_group(GROUP)
	remember()
	_heap = pivot(Vector3(0, 0.44, 0))
	_heap_handle = handle("Take a sheet", Vector3(0.8, 0.45, 0.6), Vector3(0, 0.65, 0), func(player: Player) -> void:
		if Hands.has(self, "sheet"):
			Hands.of(player).discard()
			_pile(sheets + 1)
		elif sheets > 0:
			_pile(sheets - 1)
			Hands.of(player).take(HotelSupply.make("sheet"))
			Captions.say(self, ["Still warm.", "It smells of somebody's soap.", "Initials in the corner. Not anyone's you know."][sheets % 3])
		else:
			Captions.say(self, "Empty. It won't be for long."))
	_pile(sheets)
	var timer := Timer.new()
	timer.wait_time = 5.0
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		_until_next -= 5.0
		if _until_next <= 0.0 and sheets < 6 and HotelFood.is_near(self, 14.0):
			_until_next = FALLS_EVERY
			arrive(HotelSupply.make("sheet")))
	add_child(timer)


func capture() -> Variant:
	return sheets


func restore(state: Variant) -> void:
	_pile(int(state))


func _pile(count: int) -> void:
	sheets = count
	for old: Node in _heap.get_children():
		old.queue_free()
	for i: int in count:
		var lump := pivot(Vector3(0.12 * sin(i * 2.4), 0.06 * i, 0.07 * cos(i * 2.4)), _heap)
		lump.rotation.y = i * 1.9
		HotelSupply.crumple(lump)
	_heap_handle.prompt = "Take a sheet" if count > 0 else "Hamper"


# --- Upstairs


func _drop(player: Player) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_flap, "rotation:x", 0.95, 0.22).set_trans(Tween.TRANS_SINE)
	_tween.tween_interval(0.5)
	_tween.tween_property(_flap, "rotation:x", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
	sound("hotel_hatch", _flap.position, -10.0, 1.3)
	var hands := Hands.of(player)
	if hands.item == null:
		Captions.say(self, ["Dark, and a long way down. Warm air comes up.", "Somebody is humming down there.", "The humming has stopped."][_listened % 3])
		_listened += 1
		return
	var held := hands.give()
	sound("hotel_chute", _flap.position, -6.0)
	Captions.say(self, "Down it goes." if held.id != &"tray" else "That was a tray. Down it goes.")
	await get_tree().create_timer(1.7, false).timeout
	var hampers := get_tree().get_nodes_in_group(GROUP)
	if hampers.is_empty():
		held.queue_free()
	else:
		(hampers[0] as HotelChute).arrive(held)


# --- Downstairs


## Something falls out of the pipe.
func arrive(held: Held) -> void:
	sound("hotel_chute", MOUTH, -8.0, 0.9)
	if held.id == &"sheet":
		add_child(held)
		held.position = MOUTH
		Blocks.light_from_probes(held)
		var fall := create_tween()
		fall.tween_property(held, "position", Vector3(0, 0.46 + 0.06 * sheets, 0), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.parallel().tween_property(held, "rotation", Vector3(0.8, 2.0, 0.4), 0.6)
		fall.tween_callback(func() -> void:
			held.queue_free()
			_pile(sheets + 1))
		return
	var floors := FloorManager.containing(self)
	if floors == null:
		held.queue_free()
		return
	var dropped := Hands.Dropped.new(held)
	floors.floor_root.add_child(dropped)
	dropped.global_position = to_global(MOUTH)
