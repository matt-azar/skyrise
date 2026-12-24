class_name HotelBed
extends Prop
## A bed to lie on and sleep in. It can be stripped, made or turned down.
## The still parts and the mattress come from data.

signal woke

enum { STRIPPED, MADE, DOWN }

const GROUP := &"hotel_night" # Things with in_the_night() may stir meanwhile.
const TOP := 0.56 # Of the mattress.
const DREAMS: Array[String] = [
	"You dreamed of a corridor with one more door.",
	"You dreamed that someone turned your pillow over.",
	"You dreamed you were the one making the bed.",
	"You dreamed the elevator came, and it was full of coats.",
	"You dreamed of the lobby, and it was raining there.",
	"You dreamed of a table laid for you. You were late.",
	"You dreamed the telephone rang and it was you.",
	"You dreamed of a floor between two floors.",
	"You dreamed all the clocks agreed.",
	"You dreamed this room, with the furniture the other way around.",
]

@export var room := ""
@export var width := 1.5
@export var state := MADE
@export var cover := "hotel_velvet_green"
## Chance of a dream line.
@export var dreams := 0.6

var asleep := false

var _cover: Node3D
var _spread: MeshInstance3D
var _fold: MeshInstance3D
var _folded: MeshInstance3D
var _make: Interactable
var _sleep: Interactable
var _seats: Array[Seat] = []
var _sleeper: Player


func _ready() -> void:
	remember()
	_cover = pivot(Vector3(0, TOP, 1.0))
	# One meter long, from the foot toward the pillows. Scaling it draws it up.
	_spread = part(HotelParts.shared("bed_cover %s %s" % [width, cover], func() -> Array:
		var parts: Array = [
			HotelParts.box(width + 0.05, 0.045, 1.0, 0, -0.005, -0.5, cover, 0.02),
			HotelParts.box(width - 0.3, 0.002, 1.0, 0, 0.04, -0.5, "#b9975a r0.45"),
			HotelParts.box(width - 0.36, 0.003, 1.0, 0, 0.04, -0.5, cover),
		]
		for side: float in [-1.0, 1.0]:
			parts.append(HotelParts.box(0.03, 0.3, 1.0, side * (width / 2.0 + 0.012), -0.27, -0.5, cover, 0.012))
			parts.append(HotelParts.box(0.032, 0.012, 1.0, side * (width / 2.0 + 0.012), -0.25, -0.5, "#b9975a r0.45"))
		return parts), Vector3.ZERO, _cover)
	_fold = part(HotelParts.shared("bed_fold %s" % width, func() -> Array:
		return [HotelParts.box(width + 0.07, 0.04, 0.3, 0, 0.022, 0.13, HotelParts.LINEN, 0.018),
				HotelParts.box(width + 0.075, 0.003, 0.02, 0, 0.061, 0.22, "#b9975a r0.45")]), Vector3.ZERO, _cover)
	_folded = part(HotelParts.shared("bed_folded " + cover, func() -> Array:
		return [HotelParts.box(0.62, 0.07, 0.42, 0, TOP, 0.68, HotelParts.LINEN, 0.03), HotelParts.box(0.6, 0.05, 0.4, 0, TOP + 0.07, 0.68, HotelParts.LINEN, 0.022),
				HotelParts.box(0.6, 0.1, 0.4, 0.01, TOP + 0.12, 0.67, cover, 0.04)]), Vector3.ZERO)
	_make = handle("", Vector3(width + 0.06, 0.2, 1.2), Vector3(0, TOP - 0.02, 0.42), func(_player: Player) -> void:
		_change(DOWN if state == MADE else MADE)
		sound("hotel_sheets", Vector3(0, TOP, 0), -8.0))
	var sides: Array[float] = [0.0]
	if width > 1.3:
		sides = [-width / 4.0, width / 4.0]
	for side: float in sides:
		var seat := Seat.new()
		seat.name = "Pillow%d" % (_seats.size() + 1)
		seat.prompt = "Lie down"
		seat.position = Vector3(side, 0.13, -0.68)
		seat.size = Vector3(width / sides.size(), 0.76, 1.0)
		add_child(seat)
		seat.used.connect(_on_lie_down)
		_seats.append(seat)
	_sleep = handle("Close your eyes", Vector3(width + 1.0, 1.5, 0.05), Vector3(0, 1.62, 0.5), _on_sleep)
	HotelParts.allow(_sleep, false)
	set_process(false)
	_change(state, true)
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.news.connect(_on_news)


func capture() -> Variant:
	return state


func restore(saved: Variant) -> void:
	_change(int(saved), true)


func _change(to: int, instant := false) -> void:
	state = to
	_make.prompt = ["Make the bed", "Turn down the bed", "Make the bed"][state]
	_folded.visible = state == STRIPPED
	_cover.visible = state != STRIPPED
	var length := 1.42 if state == MADE else 0.92
	if instant:
		_draw_up(length)
	else:
		create_tween().tween_method(_draw_up, _spread.scale.z, length, 0.7).set_trans(Tween.TRANS_SINE)


func _draw_up(length: float) -> void:
	_spread.scale.z = length
	_fold.position.z = -length


func _on_lie_down(player: Player) -> void:
	_sleeper = player
	HotelParts.allow(_sleep, true)
	HotelParts.allow(_make, false)
	set_process(true)
	(func() -> void: player.pitch = 0.16).call_deferred()


## Runs only while someone lies here.
func _process(_delta: float) -> void:
	if asleep or _seats.any(func(seat: Seat) -> bool: return seat.sitter != null):
		return
	set_process(false)
	HotelParts.allow(_sleep, false)
	HotelParts.allow(_make, true)
	_sleeper = null


func _on_sleep(player: Player) -> void:
	if asleep:
		return
	asleep = true
	player.frozen = true
	var dark := ColorRect.new()
	dark.color = Color(0, 0, 0, 0)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var over := CanvasLayer.new()
	over.layer = 0 # Under the captions.
	over.add_child(dark)
	add_child(over)
	var closing := create_tween()
	closing.tween_property(dark, "color:a", 1.0, 1.6)
	await closing.finished
	await get_tree().create_timer(0.8, false).timeout
	if randf() < dreams:
		var dream := DREAMS[randi() % DREAMS.size()]
		Captions.say(self, dream, 3.4)
		await get_tree().create_timer(3.8, false).timeout
	_pass_the_night()
	await get_tree().create_timer(0.7, false).timeout
	if _was_called():
		await get_tree().create_timer(1.6, false).timeout
	var opening := create_tween()
	opening.tween_property(dark, "color:a", 0.0, 2.0)
	await opening.finished
	over.queue_free()
	player.frozen = false
	asleep = false
	woke.emit()


## Time goes by unseen: one thing in the room may not be as it was.
func _pass_the_night() -> void:
	fact("hotel_slept")
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.memory["nights"] = int(hotel.memory.get("nights", 0)) + 1
		hotel.tell(&"slept", {"room": room})
	var others := HotelParts.neighbors(self, GROUP)
	if not others.is_empty() and randf() < 0.6:
		others[randi() % others.size()].call(&"in_the_night")


func _was_called() -> bool:
	var hotel := Hotel.of(self)
	if hotel == null:
		return false
	var calls := hotel.memory.get("wake_up_calls", {}) as Dictionary
	if not calls.has(room):
		return false
	calls.erase(room)
	Captions.say(self, "The telephone is ringing. You asked for this.", 4.0)
	hotel.tell(&"ring", {"to": room})
	return true


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"wake_up" and String(about.get("room", "")) == room and not room.is_empty():
		(Hotel.of(self).memory.get_or_add("wake_up_calls", {}) as Dictionary)[room] = true


func _exit_tree() -> void:
	if asleep and is_instance_valid(_sleeper):
		_sleeper.frozen = false
