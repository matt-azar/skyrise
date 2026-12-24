class_name MobyInnBed
extends Prop
## The great cold bed that Peter Coffin and Sal were spliced in, with room for
## two. Whoever sleeps in it wakes under an arm of the counterpane, and one or two things
## in the room are not where they were.

signal woke

const TOP := 0.54
const CANDLE := Vector3(-3.24, 0.49, 2.27) # On the sea chest across the room.
const HARPOONS: Array[Transform3D] = [
	Transform3D(Basis(Vector3(0, 0, 1), -0.05), Vector3(1.42, 0, 0.14)),
	Transform3D(Basis(Vector3(1, 0, 0), 0.055), Vector3(1.60, 0, 2.55)),
]

var asleep := false
var nights := 0
var is_held := false ## An arm lies over the sleeper.

var _cover: MeshInstance3D
var _slept: MeshInstance3D
var _arm: MeshInstance3D
var _harpoon: MeshInstance3D
var _candle: HotelCandle
var _glow: OmniLight3D
var _seats: Array[Seat] = []
var _sleep: Interactable
var _call: Interactable
var _calls := 0
var _sleeper: Player
var _voice: Voice


func _ready() -> void:
	remember()
	var linen := "#cfc6ae"
	for side: float in [-1.0, 1.0]:
		var pillow := MobyInnParts.add(self, "pillow", Vector3(side * 0.53, TOP - 0.01, 0.36), null, linen)
		pillow.rotation = Vector3(-0.12, side * 0.05, 0)
	_cover = MobyInnParts.add(self, "cover", Vector3(0, 0, 0.17))
	_slept = MobyInnParts.add(self, "cover_slept", Vector3(0, 0, 0.17))
	_arm = MobyInnParts.add(self, "arm", Vector3(-0.42, TOP + 0.05, 0.98))
	for cloth: MeshInstance3D in [_cover, _slept, _arm]:
		cloth.material_override = MobyInnParts.patchwork()
	_cover.rotation.y = -PI / 2.0
	_slept.rotation.y = -PI / 2.0
	_arm.rotation = Vector3(0, -PI / 2.0 + 0.12, 0)
	_harpoon = MobyInnParts.add(self, "harpoon", Vector3.ZERO)
	_candle = HotelCandle.new()
	_candle.position = CANDLE - Vector3(0, 0.02, 0)
	add_child(_candle)
	_candle.remove_from_group(FloorManager.PERSIST)
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.056, 0.012), Vector2(0.02, 0.014), Vector2(0.022, 0.034), Vector2(0, 0.034)], CANDLE, MobyInnParts.PEWTER)
	_glow = lamp(CANDLE + Vector3(0, 0.30, 0), Color("ffb870"), 0.55, 4.0)
	for side: float in [-1.0, 1.0]:
		var seat := Seat.new()
		seat.name = "Pillow%d" % (_seats.size() + 1)
		seat.prompt = "Get into bed"
		seat.position = Vector3(side * 0.53, 0.20, 0.36)
		seat.size = Vector3(1.05, 0.8, 1.5)
		add_child(seat)
		seat.used.connect(_on_lie_down)
		_seats.append(seat)
	_sleep = handle("Close your eyes", Vector3(2.6, 1.7, 0.05), Vector3(0, 1.62, 1.9), _on_sleep)
	_call = handle("Say “Queequeg!”", Vector3(1.3, 0.35, 0.5), Vector3(-0.2, TOP + 0.18, 1.0), _on_call)
	_voice = Voice.add_to(self, Vector3(0, 0.9, 0.5))
	MobyInnParts.allow(_sleep, false)
	handle("Look at the harpoon", Vector3(0.16, 2.2, 0.16), Vector3(1.42, 1.1, 0.14), func(_player: Player) -> void:
		Captions.say(self, "“A tall harpoon standing at the head of the bed.” It has been sharpened until the edge is white." if nights % 2 == 0 else "It was here when you lay down. It is by the foot of the bed now, and the edge has soap on it."))
	_show()
	set_process(false)


func capture() -> Variant:
	return {"nights": nights, "held": is_held, "lit": _candle.lit}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	nights = int(saved.get("nights", 0))
	is_held = bool(saved.get("held", false))
	_candle.set_lit(bool(saved.get("lit", true)))
	_show()


func _show() -> void:
	if nights == 0 and not is_held and not _candle.lit:
		_candle.set_lit(true)
	_cover.visible = nights == 0
	_slept.visible = nights > 0
	_arm.visible = is_held
	MobyInnParts.allow(_call, is_held)
	_harpoon.transform = HARPOONS[nights % 2]


## The light follows the candle, whoever lights or snuffs it. This runs with physics because
## the rest of the script rests while nobody lies here.
func _physics_process(_delta: float) -> void:
	if _glow.visible != _candle.lit:
		_glow.visible = _candle.lit


func _on_lie_down(player: Player) -> void:
	_sleeper = player
	MobyInnParts.allow(_sleep, true)
	sound("hotel_sheets", Vector3(0, TOP, 0.8), -8.0)
	set_process(true)
	(func() -> void: player.pitch = 0.0).call_deferred()
	if nights == 0:
		Captions.say(self, "“There’s plenty of room for two to kick about in that bed; it’s an almighty big bed that.” It is also very cold.")


func _process(_delta: float) -> void:
	var is_lying := _seats.any(func(seat: Seat) -> bool: return seat.sitter != null)
	if asleep or is_lying:
		return
	MobyInnParts.allow(_sleep, false)
	_sleeper = null
	if not is_held:
		set_process(false)
		return
	# He lets go when nobody is looking.
	var ship := Pequod.of(self)
	if ship == null or not ship.is_watched(_arm.global_position):
		is_held = false
		_show()
		set_process(false)


func _on_call(_player: Player) -> void:
	_calls += 1
	if _calls % 3 == 1:
		sound("moby_inn_snore", Vector3(0.5, 0.8, 0.5), -5.0)
		Captions.say(self, "“But his only answer was a snore.” There is nobody in the bed.")
	elif _calls % 3 == 2:
		sound("moby_inn_snore", Vector3(0.5, 0.8, 0.5), -7.0, 0.92)
		Captions.say(self, "It is only the counterpane. It has you by the shoulder.")
	else:
		sound("moby_inn_snore", Vector3(0.5, 0.8, 0.5), -10.0, 1.1)
		_voice.speak("moby_inn/twain")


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
	closing.tween_property(dark, "color:a", 1.0, 1.8)
	await closing.finished
	if MobyInnParts.tally(self, "dumplings") >= MobyInnSupper.TOO_MANY:
		Captions.say(self, "You dream of a dumpling, white, and a mile long. It goes down, and you go with it.", 4.5)
		_forget_supper()
		sound("moby_inn_whale", Vector3(0, 0.5, 2.0), -12.0, 0.7)
	elif nights % 2 == 0:
		sound("moby_inn_latch", Vector3(0.6, 1.0, 3.0), -10.0)
		Captions.say(self, "Somebody came in with a light, and was quiet about it.", 4.0)
	else:
		sound("moby_inn_puff", Vector3(0.5, 1.0, 0.5), -10.0)
		Captions.say(self, "You dream of an island. “It is not down in any map; true places never are.”", 4.0)
	await get_tree().create_timer(4.6, false).timeout
	_pass_the_night()
	sound("moby_inn_snore", Vector3(0.5, 0.8, 0.5), -8.0)
	await get_tree().create_timer(1.6, false).timeout
	player.pitch = -0.35
	var opening := create_tween()
	opening.tween_property(dark, "color:a", 0.0, 2.2)
	await opening.finished
	over.queue_free()
	player.frozen = false
	asleep = false
	Pequod.enter(self, "bed")
	woke.emit()
	await get_tree().create_timer(2.8, false).timeout
	if is_held:
		_voice.speak("moby_inn/woke")


## What happens in the night, unseen.
func _pass_the_night() -> void:
	nights += 1
	is_held = true
	_calls = 0
	_candle.set_lit(false)
	_show()
	var ship := Pequod.of(self)
	if ship != null:
		ship.memory["inn_nights"] = nights
	get_tree().call_group(MobyInnParts.NIGHT, &"in_the_night")


func _forget_supper() -> void:
	var ship := Pequod.of(self)
	if ship != null:
		ship.memory["inn_dumplings"] = 0


func _exit_tree() -> void:
	if asleep and is_instance_valid(_sleeper):
		_sleeper.frozen = false
