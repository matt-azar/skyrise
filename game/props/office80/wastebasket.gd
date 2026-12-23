class_name Office80Bin
extends Prop
## The wastebasket everyone shoots at, and the slate that keeps count.

const HEIGHT := 0.36
const TOP := 0.155
const FOOT := 0.115
const FAIR := 1.8 # Nearer than this doesn't count.
const BEST := "office80.basket.best"
const FULL := 14

var streak := 0

var _chalk: Node3D
var _best: Label3D
var _inside: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	add_to_group(Office80Throw.BINS)
	_chalk = pivot(Vector3(0.36, 0.2, -0.105))
	_chalk.rotation.x = -0.2
	words("IN A ROW", 0.036, Vector3(0, 0.128, 0.009), Color("d8d8d0"), "hand", _chalk)
	_best = words("", 0.032, Vector3(0, -0.126, 0.009), Color("d8d8d0"), "hand", _chalk)
	_handle = handle("Crumple a sheet", Vector3(0.34, 0.4, 0.34), Vector3(0, 0.2, 0), _use)
	_show_tally()


func capture() -> Variant:
	return streak


func restore(state: Variant) -> void:
	streak = int(state)
	_show_tally()


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	_handle.collision_layer = Interactable.LAYER if not _inside.is_empty() or not OfficePaper.sheet_of(held).is_empty() else 0
	_handle.prompt = "Crumple your sheet" if not OfficePaper.sheet_of(held).is_empty() else "Fish out a paper ball"


func _use(player: Player) -> void:
	if not OfficePaper.sheet_of(Hands.of(player).item).is_empty():
		Office80PaperBall.crumple(player)
	elif not _inside.is_empty():
		(_inside.pop_back() as Node3D).queue_free()
		sound("office80_paper_hit", Vector3(0, 0.2, 0), -10.0)
		Hands.of(player).take(Office80PaperBall.make())


static func radius_at(height: float) -> float:
	return lerpf(FOOT, TOP, clampf(height / HEIGHT, 0.0, 1.0))


## Lets a flying ball touch the rim and the side. True once it is in.
func meet(paper: Office80Throw) -> bool:
	var at := to_local(paper.global_position)
	var speed := global_basis.inverse() * paper.speed
	var flat := Vector2(at.x, at.z)
	var ball := Office80PaperBall.RADIUS
	if at.y > HEIGHT + ball or flat.length() > TOP + ball:
		return false
	var way := Vector3(flat.x, 0, flat.y).normalized() if flat.length() > 0.001 else Vector3.RIGHT
	var side := radius_at(at.y)
	var push := Vector3.ZERO
	if at.y > HEIGHT - 0.004:
		var out := at - (way * TOP + Vector3.UP * HEIGHT)
		if out.length() < ball:
			push = out.normalized() * (ball - out.length())
	elif flat.length() < side:
		if flat.length() > side - ball:
			push = -way * (flat.length() - side + ball)
	elif flat.length() < side + ball:
		push = way * (side + ball - flat.length())
	if push != Vector3.ZERO:
		paper.global_position = to_global(at + push)
		var into := speed.dot(push.normalized())
		if into < 0.0:
			if into < -0.4:
				sound("office80_paper_hit", at, -10.0, 1.2)
			paper.speed -= global_basis * push.normalized() * into * 1.35
	return at.y < HEIGHT - 0.1 and flat.length() < side


func score(paper: Office80Throw) -> void:
	var from := to_local(paper.from)
	var away := Vector2(from.x, from.z).length()
	sound("office80_paper_in", Vector3(0, 0.1, 0), -3.0, randf_range(0.95, 1.05))
	_settle(paper)
	if away < FAIR:
		Captions.say(self, "Too close to count.", 1.4)
		return
	streak += 1
	if streak > int(Facts.value(BEST, 0)):
		Facts.put(BEST, streak)
	_show_tally()
	sound("office80_chalk", _chalk.position, -9.0, randf_range(0.95, 1.1))
	var feet := roundi(away * 3.281)
	if streak % 5 == 0:
		Captions.say(self, "%d in a row." % streak, 1.8)
	elif feet >= 14:
		Captions.say(self, "From %d feet." % feet, 1.8)


func miss(_paper: Office80Throw) -> void:
	if streak >= 5:
		Captions.say(self, "%d, and then that." % streak, 1.8)
	if streak > 0:
		streak = 0
		_show_tally()
	_tidy()


func _settle(paper: Office80Throw) -> void:
	var node := MeshInstance3D.new()
	node.mesh = (paper.get_child(0) as MeshInstance3D).mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	paper.queue_free()
	if _inside.size() >= FULL:
		(_inside.pop_front() as Node3D).queue_free()
	add_child(node)
	var number := _inside.size()
	var layer := number / 4
	var spread := radius_at(layer * 0.055) - 0.05
	node.position = Vector3(cos(number * 1.7) * spread, 0.05 + layer * 0.055, sin(number * 1.7) * spread)
	node.rotation = Vector3(number, number * 2.0, 0)
	_inside.append(node)
	create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).tween_property(node, "position:y", node.position.y, 0.14).from(0.26)


## Only so many misses can lie about.
func _tidy() -> void:
	var lying := get_parent().find_children("*", "", false, false).filter(func(node: Node) -> bool: return node is Office80Throw)
	if lying.size() > 16:
		(lying[0] as Node).queue_free()


func _show_tally() -> void:
	for old: Node in _chalk.get_children():
		if old is MeshInstance3D:
			old.queue_free()
	var best := int(Facts.value(BEST, 0))
	_best.text = "Talley 14" if best == 0 else "Talley 14     You %d" % best
	for i: int in mini(streak, 45): # Bundles of five, like a prisoner's wall.
		var bundle := i / 5
		var x := -0.105 + (bundle % 3) * 0.085
		var y := 0.078 - (bundle / 3) * 0.066
		var stroke := box(Vector3(0.0035, 0.046, 0.0006), Vector3(x + (i % 5) * 0.011, y, 0.0085), "#dcdcd4 r1 g0.12", _chalk)
		stroke.rotation.z = 0.09 * sin(i * 7.3)
		if i % 5 == 4:
			stroke.position.x = x + 0.0165
			stroke.scale.y = 1.25
			stroke.rotation.z = 1.05
