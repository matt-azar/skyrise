extends Prop
## A great brass dial of the ages, with a lever on each side. Its hand turns the
## whole hall to one age.

const FACE := 1.62 # Height of the dial's middle.
const RADIUS := 0.56

var age := -1

var _hand: Node3D
var _levers: Array[Node3D] = []
var _tween: Tween


func _ready() -> void:
	remember()
	add_to_group(MuseumAges.GROUP)
	for i: int in MuseumAges.AGES.size():
		var way := _angle(i)
		var out := Vector3(sin(way), cos(way), 0)
		box(Vector3(0.008, 0.05, 0.006), Vector3(0, FACE, 0.066) + out * (RADIUS - 0.04), "museum_brass").rotation.z = -way
		var text := words(String(MuseumAges.AGES[i][0]).to_upper(), 0.043, Vector3(0, FACE, 0.066) + out * (RADIUS - 0.2),
				Color("2a2119"), "serif_bold")
		# Written outward, and never upside down.
		text.rotation.z = PI / 2.0 - way + (PI if way < 0.0 else 0.0)
	_hand = pivot(Vector3(0, FACE, 0.085))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.018, -0.12), Vector2(0.018, -0.12), Vector2(0.012, 0.2),
			Vector2(0.03, 0.22), Vector2(0, RADIUS - 0.06), Vector2(-0.03, 0.22), Vector2(-0.012, 0.2)]), 0.008,
			Blocks.material("#20170f r0.35 m0.6")), Vector3.ZERO, _hand)
	cylinder(0.05, 0.03, Vector3(0, 0, 0.004), "museum_brass", _hand).rotation.x = PI / 2.0
	_hand.rotation.z = -_angle(0)
	for side: int in 2:
		var x := -0.42 if side == 0 else 0.42
		var lever := pivot(Vector3(x, 0.72, 0.2))
		cylinder(0.014, 0.3, Vector3(0, 0.15, 0), "museum_brass", lever)
		ball(0.034, Vector3(0, 0.32, 0), "#1a1512 r0.25", lever)
		_levers.append(lever)
		handle("Turn back time" if side == 0 else "Turn time forward", Vector3(0.26, 0.5, 0.24), Vector3(x, 0.9, 0.22),
				_pull.bind(side))


func capture() -> Dictionary:
	return {"age": age}


func restore(state: Dictionary) -> void:
	var saved := int(state.get("age", -1))
	if saved >= 0:
		FloorManager.when_complete(MuseumAges.turn_to.bind(self, saved))


func show_age(now: int) -> void:
	if now == age:
		return
	age = now
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_hand, "rotation:z", -_angle(now), 0.8)
	sound("museum_ages_dial", Vector3(0, FACE, 0.1), -6.0, 0.8 + now * 0.035)


func _pull(_player: Player, side: int) -> void:
	var lever := _levers[side]
	var tween := create_tween()
	tween.tween_property(lever, "rotation:x", 0.7, 0.12)
	tween.tween_property(lever, "rotation:x", 0.0, 0.35)
	sound("museum_ages_lever", lever.position, -6.0)
	var next := clampi(age + (-1 if side == 0 else 1), 0, MuseumAges.AGES.size() - 1)
	if next == age:
		return
	MuseumAges.turn_to(self, next)
	var said := MuseumAges.describe(next)
	if said.is_empty():
		Captions.hush(self)
	else:
		Captions.say(self, said)
	fact("museum/time_dial")


## The marks run clockwise from lower left to lower right.
func _angle(i: int) -> float:
	return deg_to_rad(-144.0 + 24.0 * i)
