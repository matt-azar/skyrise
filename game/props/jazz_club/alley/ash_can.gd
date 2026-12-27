extends Prop
## An ash can. The lid comes off with a noise, and goes back on with a worse one.

const FINDS: Dictionary[String, String] = {
	"fish": "Fish bones and old newspaper.",
	"paper": "Torn-up sheets of music paper.",
	"ash": "Ash from the stove.",
}

@export_enum("fish", "paper", "ash") var inside := "ash"

var open := false

var _lid: Node3D
var _use: Interactable
var _heap: Node3D
var _look: Interactable
var _busy := false


func _ready() -> void:
	remember()
	_lid = pivot(Vector3.ZERO)
	part(LullShapes.mesh("AshLid"), Vector3(0, 0.014, 0), _lid)
	_fill()
	_use = handle("", Vector3(0.52, 0.16, 0.52), Vector3(0, 0.66, 0), func(_by: Player) -> void: _toggle())
	_look = handle("Look inside", Vector3(0.44, 0.1, 0.44), Vector3(0, 0.6, 0), func(_by: Player) -> void: Captions.say(self, FINDS[inside], 4.0))
	_show(true)


func _fill() -> void:
	_heap = pivot(Vector3(0, 0.44, 0))
	var heap := _heap
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(inside)
	part(Shapes.sphere(Vector3(0.42, 0.14, 0.42), Blocks.material("#3a3733 r1" if inside == "ash" else "#4a4238 r1"), 14), Vector3(0, -0.02, 0), heap)
	if inside == "fish":
		for k: int in 3:
			var fish := pivot(Vector3(dice.randf_range(-0.07, 0.07), 0.055 + k * 0.012, dice.randf_range(-0.07, 0.07)), heap)
			fish.rotation.y = k * 2.2
			tube([Vector3(-0.1, 0, 0), Vector3(0.08, 0.006, 0)], 0.003, "#e8dfc8 r0.7", fish)
			for i: int in 6:
				tube([Vector3(-0.075 + i * 0.025, 0, -0.012 - i * 0.004), Vector3(-0.07 + i * 0.025, 0, 0.012 + i * 0.004)], 0.0016, "#e8dfc8 r0.7", fish)
			part(Shapes.sphere(Vector3(0.05, 0.014, 0.036), Blocks.material("#cfc6ae r0.6"), 10), Vector3(0.1, 0.004, 0), fish)
	elif inside == "paper":
		for k: int in 9:
			part(LullShapes.mesh("PaperA" if k % 2 == 0 else "PaperB"), Vector3(dice.randf_range(-0.13, 0.13), 0.02 + dice.randf() * 0.03, dice.randf_range(-0.13, 0.13)), heap).rotation.y = k * 1.7


func _toggle() -> void:
	if _busy:
		return
	open = not open
	_show(false)


func _show(instant: bool) -> void:
	_use.prompt = "Put the lid back" if open else "Lift the lid"
	LullAlley.allow(_look, open)
	_heap.visible = open or not instant
	_use.position = Vector3(0.0, 0.28, 0.3) if open else Vector3(0, 0.66, 0)
	var aside := Transform3D(Basis(Vector3.RIGHT, 1.28), Vector3(0, 0.27, 0.27))
	var on := Transform3D(Basis.IDENTITY, Vector3(0, 0.61, 0))
	if instant:
		_lid.transform = aside if open else on
		return
	_busy = true
	var above := Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.85, 0.22))
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_lid, ^"transform", above, 0.25)
	move.tween_property(_lid, ^"transform", aside if open else on, 0.28)
	move.tween_callback(func() -> void:
		_busy = false
		_heap.visible = open
		sound("jazz_alley_lid" if open else "jazz_alley_lid_on", Vector3(0, 0.5, 0), -3.0, randf_range(0.95, 1.05))
		var club := Lull.of(self)
		if club != null:
			club.tell(&"alley_noise", {}))


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	open = bool(state)
	_show(true)
