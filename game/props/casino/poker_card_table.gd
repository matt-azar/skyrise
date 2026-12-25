class_name CasinoPokerCardTable
extends Prop
## What the card room's tables share: a place to sit and look around from, cards that come
## out of the dealing box, chips, and Lena Quill's voice from a brass grille.

const TOP := 0.76
const TURN := 0.0016 # Radians for each dot the mouse moves.
const FAR := Vector2(0.75, 0.32) # How far a seated player can turn.

var _station: PropStation
var _voice: Voice
var _dice := RandomNumberGenerator.new()
var _eyes: Transform3D
var _turned := Vector2.ZERO


## The station, with a camera that the mouse turns a little.
func sit_down(prompt: String, size: Vector3, at: Vector3, eye: Vector3, focus: Vector3, field: float) -> void:
	_station = station(prompt, "", size, at, eye, focus)
	_station.field_of_view = field
	_eyes = _station.view.transform
	_station.began.connect(func() -> void:
		_turned = Vector2.ZERO
		_station.view.transform = _eyes)
	_station.finished.connect(Captions.offer.bind(self, []))
	_station.pressed.connect(_look_about)


func grille(at: Vector3) -> void:
	_voice = Voice.add_to(self, at)
	_voice.name = "Lena"


## Lena says a line from data/voices/casino_poker.json. Short calls have no subtitle,
## because the words on screen say more.
func call_out(id: String, subtitle := false) -> void:
	if _voice == null:
		grille(Vector3(0, TOP + 0.3, 0))
	_voice.earshot = 9.0 if subtitle else 0.0
	_voice.speak("casino_poker/" + id)


func chips_at(at: Vector3, size := 1.0) -> HotelChipStack:
	var stack := CasinoPokerChips.new()
	stack.position = at
	stack.scale = Vector3.ONE * size
	add_child(stack)
	return stack


## A card lying face down where cards come from.
func new_card(code: int, from: Vector3, size := 1.0) -> HotelPlayingCard:
	var card := HotelPlayingCard.make(code)
	card.position = from
	card.scale = Vector3.ONE * size
	add_child(card)
	return card


## Slides cards off the table and lets them go.
func muck(gone: Array, to: Vector3) -> void:
	for card: HotelPlayingCard in gone:
		card.slide(to, false, 0.0, 0.0, card != gone[0])
		get_tree().create_timer(0.55, false).timeout.connect(card.queue_free)


func clatter(at: Vector3, loud := -10.0) -> void:
	sound("hotel_chips", at, loud, _dice.randf_range(0.9, 1.1))


func pause(seconds: float) -> void:
	await get_tree().create_timer(maxf(seconds, 0.01), false).timeout


func _look_about(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion == null:
		return
	_turned -= motion.screen_relative * TURN * Settings.mouse_sensitivity
	_turned = _turned.clamp(-FAR, FAR)
	_station.view.transform = Transform3D(Basis(Vector3.UP, _turned.x) * _eyes.basis * Basis(Vector3.RIGHT, _turned.y), _eyes.origin)
