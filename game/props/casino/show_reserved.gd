class_name CasinoShowReserved
extends CasinoShowTable
## The table that is always set for one. Its lamp can be put out, and is on again as soon as
## nobody looks. After each show there is something new on it.

const LEFT: Array[String] = ["", "a gardenia", "a matchbook with a lipstick kiss", "a half-finished glass, still cold", "an autograph book, open at your name"]
const CARDS: Array[String] = [
	"Reserved.",
	"“A little late on the coral. Lovely otherwise.”",
	"“Better tonight. Same time tomorrow?”",
	"“I have seen it four hundred times. That was the good one.”",
	"“Would you sign this? It is for a friend.”"]

var seen := 0 ## Shows it has had a card for.

var _card: Label3D
var _things: Node3D
var _wait := 0.0


func _make() -> void:
	super()
	remove_from_group(&"casino_show_tables") # It counts for nobody else.
	on = true
	cylinder(0.12, 0.012, Vector3(0, 0.746, 0.2), "#f4efe2 r0.3")
	lathe([Vector2(0.035, 0.0), Vector2(0.006, 0.01), Vector2(0.006, 0.09), Vector2(0.05, 0.14), Vector2(0.052, 0.17)], Vector3(0.17, 0.74, 0.1), "#dfeaf0 r0.05 a0.35")
	box(Vector3(0.012, 0.004, 0.17), Vector3(0.155, 0.744, 0.22), "chrome")
	box(Vector3(0.012, 0.004, 0.17), Vector3(-0.155, 0.744, 0.22), "chrome")
	part(Shapes.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0, 0.1)]), 0.05, Blocks.material("#c8452f r0.8")), Vector3(0, 0.752, 0.2))
	var card := box(Vector3(0.15, 0.09, 0.003), Vector3(-0.19, 0.786, 0.02), "#f4efe2 r0.7")
	card.rotation = Vector3(-0.25, 0.3, 0)
	_card = words("RESERVED", 0.019, Vector3(0, 0, 0.003), Color("7c1e26"), "script", card)
	_things = pivot(Vector3(0.05, 0.742, 0.36))
	handle("Read the card", Vector3(0.18, 0.12, 0.08), Vector3(-0.19, 0.79, 0.03), func(_player: Player) -> void: read())
	FloorManager.when_complete(_after_show)


func read() -> void:
	sound("page", Vector3(-0.19, 0.79, 0.03), -12.0)
	Captions.say(self, CARDS[_gift()] if seen > 0 else "“Reserved. Party of one.” The ink is fresh.", 4.5)


func show_lamp(now: bool) -> void:
	super(now)
	set_process(not on)
	_wait = 1.5


func _process(delta: float) -> void:
	_wait -= delta
	var casino := Casino.of(self)
	if _wait <= 0.0 and (casino == null or not casino.is_watched(to_global(lamp_at + Vector3(0, 0.15, 0)))):
		show_lamp(true)


func _after_show() -> void:
	_set_out()
	var stage := CasinoShowStage.of(self)
	if stage != null:
		stage.ended.connect(func(_called: bool) -> void:
			seen += 1
			_set_out())


## Which of LEFT is on the table now.
func _gift() -> int:
	return 1 + (seen - 1) % (LEFT.size() - 1) if seen > 0 else 0


func _set_out() -> void:
	for old: Node in _things.get_children():
		old.queue_free()
	match _gift():
		1:
			for i: int in 7:
				var petal := part(Shapes.sphere(Vector3(0.035, 0.014, 0.05), Blocks.material("#fbf6e8 r0.6"), 8), Vector3(0, 0.014, 0.024).rotated(Vector3.UP, TAU * i / 7.0), _things)
				petal.rotation.y = TAU * i / 7.0
			ball(0.012, Vector3(0, 0.02, 0), "#e8d890 r0.6", _things)
		2:
			box(Vector3(0.05, 0.006, 0.055), Vector3(0, 0.003, 0), "#12595c r0.5", _things)
			box(Vector3(0.02, 0.001, 0.009), Vector3(0, 0.007, 0), "#c8203a r0.4", _things)
		3:
			cylinder(0.034, 0.09, Vector3(0, 0.045, 0), "#dfeaf0 r0.05 a0.3", _things)
			cylinder(0.031, 0.035, Vector3(0, 0.02, 0), "#c07a28 r0.1 a0.8", _things)
		4:
			box(Vector3(0.18, 0.01, 0.12), Vector3(0, 0.005, 0), "#3a1730 r0.6", _things)
			box(Vector3(0.17, 0.004, 0.11), Vector3(0, 0.012, 0), "#f4efe2 r0.8", _things)
	if seen > 0:
		handle("Look at " + LEFT[_gift()], Vector3(0.16, 0.1, 0.12), Vector3(0, 0.05, 0), func(_player: Player) -> void:
			Captions.say(self, CARDS[_gift()], 4.5), _things)


func capture() -> Dictionary:
	return {"on": true, "seen": seen}


func restore(state: Dictionary) -> void:
	seen = int(state.get("seen", 0))
	show_lamp(true)
	_set_out()
