extends Prop
## The brass line in the floor. Standing on one of its marks turns the hall to
## that age. The origin is the first mark, and the line runs along +Z. The names
## are read walking that way.

const STEP := 1.45
const NEAR := 0.42

var _glow: OmniLight3D
var _lit: MeshInstance3D
var _here := -1
var _tween: Tween
var _player: Player


func _ready() -> void:
	add_to_group(MuseumAges.GROUP)
	for i: int in MuseumAges.AGES.size():
		if String(MuseumAges.AGES[i][0]).is_empty():
			continue
		var name_text := words(String(MuseumAges.AGES[i][0]).to_upper(), 0.085, Vector3(-0.36, 0.008, i * STEP - 0.03),
				Color("c9a765"), "serif_bold")
		name_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_text.rotation = Vector3(-PI / 2.0, PI, 0)
		var age_text := words(String(MuseumAges.AGES[i][1]), 0.05, Vector3(-0.36, 0.008, i * STEP - 0.115), Color("a88f62"), "serif")
		age_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		age_text.rotation = Vector3(-PI / 2.0, PI, 0)
	_lit = cylinder(0.2, 0.004, Vector3(0, 0.0075, 0), "#ffcf7a g1.6")
	_lit.visible = false
	_glow = lamp(Vector3(0, 0.25, 0), Color(1.0, 0.78, 0.45), 0.0, 1.6)
	_glow.visible = false


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player") as Player
		if _player == null:
			return
	stand(to_local(_player.global_position))


## Which mark somebody at `at` stands on, and what that sets off.
func stand(at: Vector3) -> void:
	var mark := roundi(at.z / STEP)
	if absf(at.y) > 0.5 or mark < 0 or mark >= MuseumAges.AGES.size() \
			or Vector2(at.x, at.z - mark * STEP).length() > NEAR:
		mark = -1
	if mark == _here:
		return
	_here = mark
	if mark >= 0:
		MuseumAges.turn_to(self, mark)


func show_age(now: int) -> void:
	_lit.visible = true
	_glow.visible = true
	_glow.light_energy = 0.9
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_lit, "position:z", now * STEP, 0.6)
	_tween.tween_property(_glow, "position:z", now * STEP, 0.6)
