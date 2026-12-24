extends Prop
## The brass mail chute beside the elevator, one length of it on each storey and
## a box at the bottom. A letter posted upstairs falls past the glass below.
## Now and then one falls that nobody here posted.

@export var storey := 0

const GROUP := &"hotel_mail_chute"
const TOP := 4.0
const SECONDS := 0.8 # For one storey.

var is_open := false

var _voice: Array[String] = ["hotel_letter_fall", "hotel_letter_land"]
var _door: Node3D
var _door_handle: Interactable
var _pile: Node3D
var _take_handle: Interactable
var _reply: Document
var _hotel: Hotel
var _ticks := 0


func _ready() -> void:
	add_to_group(GROUP)
	_hotel = Hotel.of(self)
	var low := 1.3 if storey == 0 else 0.0
	var slot := 1.57 if storey == 0 else 1.27
	var pane := box(Vector3(0.262, TOP - low, 0.004), Vector3(0, (TOP + low) / 2.0, 0.1), "glass")
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Unlit, because light on the pane would hide the letters behind it.
	var clear := StandardMaterial3D.new()
	clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	clear.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	clear.albedo_color = Color(0.45, 0.55, 0.5, 0.1)
	pane.material_override = clear
	words("LETTERS", 0.036, Vector3(0, slot - 0.075, 0.1165), Color(0.16, 0.1, 0.05), "deco")
	handle("Post a letter", Vector3(0.34, 0.3, 0.06), Vector3(0, slot, 0.12), _on_slot)
	if storey > 0:
		handle("Take an envelope", Vector3(0.2, 0.2, 0.12), Vector3(-0.28, 1.09, 0.06), func(player: Player) -> void:
			sound("page", Vector3(-0.28, 1.1, 0.1), -14.0)
			Hands.of(player).take(HotelPost.letter()))
	else:
		_add_box()
	if _hotel != null:
		_hotel.news.connect(_on_news)
		_hotel.restored.connect(_show)
	# Something for a player who stands still for a while.
	var timer := Timer.new()
	timer.wait_time = 23.0 + storey
	timer.autostart = true
	timer.timeout.connect(_on_tick)
	add_child(timer)


## Shows a letter falling past, from the ceiling to the floor or the box.
func fall(from: float) -> void:
	if from <= storey:
		return
	await get_tree().create_timer((from - storey - 1.0) * SECONDS + 0.2, false).timeout
	if HotelBehindBack.distance(self) < 25.0:
		_drop(TOP)


func letters() -> int:
	return int(_hotel.memory.get("mail_letters", 0)) if _hotel != null else 0


func _on_slot(player: Player) -> void:
	if not Hands.has(self, "letter"):
		Captions.say(self, "You have nothing to post.")
		return
	var held := Hands.carried(self)
	var to := String(held.data.get("to", ""))
	Hands.of(player).discard()
	sound("hotel_flap", Vector3(0, 1.3, 0.1), -10.0)
	_drop(1.5 if storey == 0 else 1.2)
	if _hotel != null:
		_hotel.memory["mail_letters"] = letters() + 1
		_hotel.memory["mail_posted"] = true
		_hotel.tell(&"mail", {"to": to, "storey": storey})
	fact("hotel_mail_chute")


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"mail":
		# News from elsewhere has no storey: it came down from the top.
		fall(float(about.get("storey", 3.5)))
		_show.call_deferred()


func _on_tick() -> void:
	if storey > 0 and HotelBehindBack.distance(self) < 7.0 and randf() < 0.3:
		get_tree().call_group(GROUP, &"fall", 4.5) # From above the top floor.
	if storey == 0 and _hotel != null and letters() > 0 and not is_open and HotelBehindBack.distance(self) > 4.0:
		_ticks += 1
		if _ticks >= 2: # Collected. Somebody has answered.
			_ticks = 0
			_hotel.memory["mail_letters"] = 0
			_hotel.memory["mail_answered"] = true
			_show()


func _drop(from: float) -> void:
	var low := 1.25 if storey == 0 else 0.0
	var letter := pivot(Vector3(randf_range(-0.04, 0.04), from, 0.05))
	box(Vector3(0.16, 0.1, 0.004), Vector3.ZERO, "#efe6d0 r0.8 g0.15", letter)
	letter.rotation = Vector3(0, 0, randf_range(-1.2, 1.2))
	var seconds := maxf((from - low) / TOP * SECONDS, 0.12)
	sound(_voice[0], Vector3(0, minf(from, 2.0), 0.1), -12.0, randf_range(0.9, 1.1))
	var tween := create_tween()
	tween.tween_property(letter, "position:y", low, seconds)
	tween.parallel().tween_property(letter, "rotation:z", letter.rotation.z + randf_range(-2.0, 2.0), seconds)
	tween.tween_callback(func() -> void:
		letter.queue_free()
		if storey == 0:
			sound(_voice[1], Vector3(0, 0.7, 0.1), -10.0))


# --- The box in the hall


func _add_box() -> void:
	_door = pivot(Vector3(-0.21, 0.865, 0.255))
	rounded(Vector3(0.42, 0.72, 0.018), 0.005, Vector3(0.21, 0, 0), "hotel_brass", _door)
	for size: Vector3 in [Vector3(0.36, 0.008, 0.006), Vector3(0.3, 0.008, 0.006)]:
		for side: float in [-1.0, 1.0]:
			box(size, Vector3(0.21, side * (0.33 if size.x > 0.33 else 0.31), 0.01), "hotel_gold", _door)
	words("THE EVENHOLM", 0.034, Vector3(0.21, 0.2, 0.0098), Color(0.16, 0.1, 0.05), "deco", _door)
	words("Collected at 6 and 6", 0.024, Vector3(0.21, 0.14, 0.0098), Color(0.16, 0.1, 0.05), "serif", _door)
	ball(0.014, Vector3(0.37, 0, 0.02), "hotel_gold", _door)
	_door_handle = handle("", Vector3(0.42, 0.72, 0.04), Vector3(0.21, 0, 0), func(_player: Player) -> void: _swing(not is_open), _door)
	_pile = pivot(Vector3(0, 0.505, 0.12))
	for i: int in 7:
		var letter := box(Vector3(0.17, 0.005, 0.11), Vector3(sin(i * 2.0) * 0.05, 0.004 + i * 0.006, cos(i * 3.0) * 0.03), "#efe6d0 r0.8", _pile)
		letter.rotation.y = sin(i * 5.0) * 0.6
	_take_handle = handle("Take a letter back", Vector3(0.36, 0.2, 0.2), Vector3(0, 0.6, 0.13), func(player: Player) -> void:
		_hotel.memory["mail_letters"] = letters() - 1
		_show()
		Hands.of(player).take(HotelPost.letter("To whom it may concern")))
	_show()


func _swing(now: bool) -> void:
	is_open = now
	sound("hotel_flap", _door.position, -8.0, 0.8)
	create_tween().tween_property(_door, "rotation:y", -1.9 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	_show()


func _show() -> void:
	if storey > 0:
		return
	_door_handle.prompt = "Close the mailbox" if is_open else "Open the mailbox"
	for i: int in _pile.get_child_count():
		(_pile.get_child(i) as Node3D).visible = i < letters()
	_take_handle.enabled = is_open and letters() > 0
	_take_handle.collision_layer = Interactable.LAYER if _take_handle.enabled else 0
	if _reply == null and _hotel != null and _hotel.memory.get("mail_answered", false):
		_reply = Document.new()
		_reply.name = "Reply"
		_reply.text = "hotel_common/mail_reply"
		_reply.lying = false
		_reply.position = Vector3(0, 0.82, 0.06)
		_reply.rotation.x = -0.12
		add_child(_reply)
	if _reply != null: # Only once the door is out of the way.
		_reply.enabled = is_open
		_reply.collision_layer = Interactable.LAYER if is_open else 0
