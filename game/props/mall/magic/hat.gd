extends Prop
## The hat on the pedestal. There is more in it than there is hat.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const Novelty := preload("res://game/props/mall/magic/novelty.gd")
const ORDER: Array[String] = ["flowers", "scarf", "chicken", "egg", "note", "clock", "hat", "carrot"]
const WORDS := {
	"flowers": "Paper flowers. Slightly crushed.", "scarf": "A scarf. It is tied to another scarf.", "chicken": "A rubber chicken. It was expecting someone else.",
	"egg": "An egg, still warm.", "clock": "An alarm clock.", "hat": "A smaller hat.", "carrot": "Half a carrot.", "note": "A note, in very small handwriting."}

var pulls := 0

var _hat: Node3D
var _busy := false


func _ready() -> void:
	remember()
	add_to_group(Kit.WAND)
	set_meta(&"middle", Vector3(0, 1.1, 0))
	_hat = pivot(Vector3(0, 0.97, 0))
	var silk := part(Kit.hat(), Vector3(0, 0.29, 0), _hat)
	silk.rotation.x = PI
	silk.scale = Vector3.ONE * 2.05
	silk.visibility_range_end = 0.0
	handle("Reach into the hat", Vector3(0.5, 0.36, 0.5), Vector3(0, 1.12, 0), _reach)


func capture() -> Variant:
	return pulls


func restore(state: Variant) -> void:
	pulls = int(state)


func waved(_player: Player) -> void:
	_wobble()
	Kit.sparkle(self, Vector3(0, 1.3, 0), Color("ff9cc8"), 60, 1.8)
	sound("mall_magic_tada", Vector3(0, 1.2, 0), -10.0)
	for i: int in 9:
		var petal := part(Shapes.sphere(Vector3(0.05, 0.016, 0.05), Blocks.material(Novelty.SCARVES[i % 7] + " r0.9"), 8), Vector3(0, 1.2, 0))
		var way := Vector3(sin(i * 0.7), 0, cos(i * 0.7)) * randf_range(0.2, 0.5)
		var tween := create_tween()
		tween.tween_property(petal, "position", way * 0.6 + Vector3(0, 1.9, 0), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(petal, "position", way * 1.5 + Vector3(0, 0.02, 0), 2.4).set_trans(Tween.TRANS_SINE)
		tween.tween_interval(6.0)
		tween.tween_callback(petal.queue_free)


func _reach(player: Player) -> void:
	if _busy:
		return
	_busy = true
	_wobble()
	sound("mall_magic_slide", Vector3(0, 1.2, 0), -10.0, 0.7)
	await get_tree().create_timer(0.35, false).timeout
	_busy = false
	var what := ORDER[pulls % ORDER.size()]
	pulls += 1
	sound("mall_magic_poof", Vector3(0, 1.2, 0), -12.0, 1.4)
	Hands.of(player).take(_note() if what == "note" else Novelty.make(what))
	Captions.say(self, WORDS[what])


func _wobble() -> void:
	var tween := create_tween()
	for i: int in 4:
		tween.tween_property(_hat, "rotation:z", 0.1 * (1.0 if i % 2 == 0 else -1.0) * (1.0 - i * 0.2), 0.07)
	tween.tween_property(_hat, "rotation:z", 0.0, 0.07)


func _note() -> Held:
	var held := Held.new(&"mall_hat_note", "Small note", Vector3(0.09, 0.005, 0.07))
	box(Vector3(0.1, 0.0008, 0.066), Vector3(0, 0.001, 0), "#f4ecd0 r0.9", held)
	var line := words("Please knock.\nSome of us work nights.", 0.0095, Vector3(0, 0.002, 0), Color("30304a"), "hand", held)
	line.rotation.x = -PI / 2.0
	held.pose = Transform3D(Basis.from_euler(Vector3(1.15, 0, 0.05)), Vector3(0.05, -0.08, -0.22))
	held.verb = "Read"
	held.on_use = func(_player: Player) -> void: Captions.say(held, "\"Please knock. Some of us work nights.\"")
	return held
