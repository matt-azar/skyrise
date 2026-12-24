class_name HotelMagicHat
extends HotelStory
## Lomax's top hat, which is where things turn up, and three linked rings.

const GROUP := &"hotel_hat"
const SILK: Array[String] = ["#b0203a r0.5", "#d8a030 r0.5", "#1f6a5c r0.5", "#4a3a8c r0.5"]

## Things that vanished somewhere else, waiting to be found in here.
var inside_it: Array[Held] = []

var _rings: Array[Node3D] = []
var _linked := true
var _busy := false


func _ready() -> void:
	add_to_group(GROUP)
	handle("Reach into the hat", Vector3(0.3, 0.2, 0.3), Vector3(-0.12, 0.13, 0), _reach)
	for i: int in 3:
		var ring := pivot(_ring_at(i, true))
		var path: Array[Vector3] = []
		for step: int in 33:
			var angle := TAU * step / 32.0
			path.append(Vector3(cos(angle), sin(angle), 0) * 0.095)
		tube(path, 0.0045, "chrome", ring)
		ring.rotation.y = [0.5, -0.5, 0.45][i]
		_rings.append(ring)
	handle("Pull the rings", Vector3(0.24, 0.34, 0.16), Vector3(0.24, 0.26, 0), func(_by: Player) -> void: _pull())
	begin_story()


func _ring_at(i: int, linked: bool) -> Vector3:
	return Vector3(0.24, 0.36 - i * 0.125, 0) if linked else Vector3(0.24 + (i - 1) * 0.045, 0.33, (i - 1) * 0.05)


## Solid rings, apart and together again.
func _pull() -> void:
	if _busy:
		return
	_busy = true
	_linked = not _linked
	sound("hotel_rings", Vector3(0.24, 0.25, 0), -8.0, randf_range(0.95, 1.05))
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i: int in 3:
		tween.tween_property(_rings[i], "position", _ring_at(i, _linked), 0.45)
		tween.tween_property(_rings[i], "rotation:y", _rings[i].rotation.y + PI * (1 if i % 2 == 0 else -1), 0.45)
	await tween.finished
	_busy = false
	if tally("pulls") == 1:
		Captions.say(self, "Solid steel. There is no gap in any of them.")


func _reach(by: Player) -> void:
	if _busy:
		return
	sound("hotel_sheet", Vector3(-0.12, 0.2, 0), -22.0, 1.9)
	var notes := shared()
	if notes.has("lomax_card"):
		var card := int(notes["lomax_card"])
		notes.erase("lomax_card")
		var held := Held.new(&"playing_card", "Your card", Vector3(0.074, 0.003, 0.104))
		sheet(HotelCardTrick.CARD, HotelCardTrick.face(card), Vector3(0, 0.001, 0), held).rotation.x = -PI / 2.0
		held.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.08, -0.07, -0.26))
		Hands.of(by).take(held)
		sound("hotel_flourish", Vector3(0, 0.2, 0), -12.0, 1.2)
		Captions.say(self, "This one.")
		return
	while not inside_it.is_empty():
		var lost: Held = inside_it.pop_front()
		if is_instance_valid(lost):
			Hands.of(by).take(lost)
			sound("hotel_flourish", Vector3(0, 0.2, 0), -12.0, 1.2)
			Captions.say(self, "%s, exactly as it was." % lost.title)
			return
	match (tally("reaches") - 1) % 5:
		0:
			_draw_silk()
		1:
			Captions.say(self, "Your arm goes in up to the shoulder. The hat is a foot tall.")
		2:
			var held := Held.new(&"silk_flowers", "Paper flowers", Vector3(0.14, 0.3, 0.14))
			for i: int in 7:
				var out := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.045 * sqrt(i / 2.0)
				tube([Vector3.ZERO, Vector3(out.x * 0.4, 0.12, out.z * 0.4), Vector3(out.x, 0.24, out.z)] as Array[Vector3], 0.002, "#2f6a3c r0.7", held)
				part(Shapes.sphere(Vector3(0.05, 0.034, 0.05), Blocks.material(SILK[i % 4])), Vector3(out.x, 0.25, out.z), held)
			held.pose = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0.18, -0.36, -0.46))
			Hands.of(by).take(held)
		3:
			Captions.say(self, "Something warm. It moves over to make room.")
		4:
			Captions.say(self, "A hand, gloved, which shakes yours and lets go.")


## One silk after another, knotted together, longer than the hat is deep.
func _draw_silk() -> void:
	_busy = true
	var chain := pivot(Vector3(-0.12, 0.24, 0))
	for i: int in 14:
		var piece := pivot(Vector3.ZERO, chain)
		var cloth := PackedVector2Array([Vector2(-0.008, 0), Vector2(0.008, 0), Vector2(0.034, 0.05), Vector2(0.022, 0.1), Vector2(0.006, 0.13), Vector2(-0.006, 0.13), Vector2(-0.026, 0.09), Vector2(-0.03, 0.04)])
		part(Shapes.prism(cloth, 0.004, Blocks.material(SILK[i % 4])), Vector3.ZERO, piece).rotation.y = i * 0.9
		sound("hotel_sheet", chain.position, -26.0, 2.2 + i * 0.05)
		for other: Node3D in chain.get_children():
			create_tween().tween_property(other, "position:y", other.position.y + 0.12, 0.16)
		await pause(0.17)
	Captions.say(self, "That is more silk than there is hat.")
	await pause(1.2)
	var fall := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for piece: Node3D in chain.get_children():
		fall.tween_property(piece, "position:y", -0.1, 0.5 + piece.position.y * 0.2)
	await fall.finished
	chain.queue_free()
	_busy = false


func _exit_tree() -> void:
	for lost: Held in inside_it:
		if is_instance_valid(lost) and not lost.is_inside_tree():
			lost.queue_free()
