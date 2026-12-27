class_name SubwayHorseshoePit
extends Prop
## The coachmen's game: four horseshoes, a stake in a box of sand, and a line to
## throw from. The stake is at the origin and the line at +Z.

const LINE := 5.8
const STAKE := 0.36
const BESIDE := 0.32 ## Near enough for a point, from the stake to the middle of the shoe.
const BOX := Vector2(0.95, 1.1) ## Half the sand.
const PEGS := Vector3(1.32, 1.02, 6.02)

var points: Array[int] = []
var best := 0
var left := 4

var _pegs: Array[Node3D] = []
var _flying: Array[Hands.Dropped] = []
var _still: Array[float] = []
var _take: Interactable
var _chalk: Label3D


func _ready() -> void:
	remember()
	add_to_group(SubwayHorseshoe.PITS)
	var stake := StaticBody3D.new()
	add_child(stake)
	stake.name = "Stake"
	Blocks.add_shape(stake, "Solid", Vector3(0.025, STAKE + 0.3, 0.025), Vector3(0, (STAKE - 0.3) / 2.0, 0))
	cylinder(0.0125, STAKE, Vector3(0, STAKE / 2.0, 0), "#6f6a63 r0.35 m0.9", stake)
	ball(0.015, Vector3(0, STAKE, 0), "#6f6a63 r0.35 m0.9", stake)
	for i: int in 4:
		var shoe := SubwayHorseshoe.figure()
		shoe.rotation = Vector3.ZERO
		shoe.position = PEGS + Vector3((i - 1.5) * 0.19, -0.06, 0.015)
		add_child(shoe)
		_pegs.append(shoe)
	_take = handle("Take a horseshoe", Vector3(0.84, 0.34, 0.16), PEGS + Vector3(0, -0.04, 0), _on_taken)
	_chalk = words("", 0.09, PEGS + Vector3(0, -0.36, 0.022), Color("ddd8ca"), "hand")
	Blocks.light_from_probes(self)
	_show()
	set_physics_process(false)


func capture() -> Variant:
	return {"best": best, "points": points}


## Shoes left lying go back on their pegs when the floor is left.
func restore(state: Variant) -> void:
	best = int((state as Dictionary).best)
	points.assign(((state as Dictionary).points as Array).map(func(value: Variant) -> int: return int(value)))
	left = 4
	_show()


## Watches a shoe that was thrown until it lies still.
func follow(shoe: Hands.Dropped) -> void:
	if to_local(shoe.global_position).length() > 14.0:
		return
	shoe.set_meta(&"counts", to_local(shoe.global_position).z > LINE - 0.45)
	_flying.append(shoe)
	_still.append(0.0)
	shoe.body_entered.connect(_on_struck.bind(shoe))
	set_physics_process(true)


func _on_taken(player: Player) -> void:
	if left == 0 or points.size() >= 4:
		gather(player)
		return
	left -= 1
	sound("subway_shoe_pick", PEGS, -8.0)
	Hands.of(player).take(SubwayHorseshoe.new())
	_show()


## Every shoe goes back on its peg, and the count starts again.
func gather(player: Player) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"loose_things"):
		var fallen := node as Hands.Dropped
		if fallen != null and fallen.item is SubwayHorseshoe:
			fallen.queue_free()
	if Hands.has(self, "subway_horseshoe"):
		Hands.of(player).discard()
	_flying.clear()
	_still.clear()
	points.clear()
	left = 4
	sound("subway_shoe_pick", PEGS, -5.0, 0.9)
	_show()


func _physics_process(delta: float) -> void:
	for i: int in range(_flying.size() - 1, -1, -1):
		var shoe := _flying[i] if is_instance_valid(_flying[i]) else null
		if shoe == null or shoe.is_queued_for_deletion():
			_flying.remove_at(i)
			_still.remove_at(i)
			continue
		var at := to_local(shoe.global_position)
		if at.y < 0.09 and shoe.linear_damp < 1.0: # It has landed.
			var in_sand := absf(at.x) < BOX.x and absf(at.z) < BOX.y
			shoe.linear_damp = 5.0 if in_sand else 1.2
			shoe.angular_damp = 6.0 if in_sand else 2.5
			sound("subway_shoe_sand" if in_sand else "subway_shoe_ground", at, -5.0, randf_range(0.94, 1.06))
		_still[i] = _still[i] + delta if shoe.linear_velocity.length() < 0.06 else 0.0
		if _still[i] > 0.35:
			_flying.remove_at(i)
			_still.remove_at(i)
			_count(shoe)
	if _flying.is_empty():
		set_physics_process(false)


func _on_struck(body: Node, shoe: Hands.Dropped) -> void:
	if body.name == &"Stake" and body.get_parent() == self and shoe.linear_velocity.length() > 0.4:
		sound("subway_shoe_stake", to_local(shoe.global_position), -3.0, randf_range(0.97, 1.03))


## Three points round the stake, two leaning on it, one beside it.
func worth(shoe: Node3D) -> int:
	var at := to_local(shoe.global_position)
	if at.y < STAKE:
		var foot := shoe.to_local(to_global(Vector3(0, at.y, 0)))
		if absf(foot.x) < SubwayHorseshoe.INNER.x and foot.z > -0.08 and foot.z < SubwayHorseshoe.INNER.y:
			return 3
	var away := Vector2(at.x, at.z).length()
	if absf(shoe.global_basis.y.y) < 0.85 and away < 0.16:
		return 2
	return 1 if away < BESIDE else 0


func _count(shoe: Hands.Dropped) -> void:
	if points.size() >= 4:
		return
	if not bool(shoe.get_meta(&"counts", false)):
		Captions.say(self, "Throw from behind the line.")
		return
	var made := worth(shoe)
	points.append(made)
	sound("bowling_chalk", PEGS, -14.0)
	fact("subway_horseshoe_%d" % made)
	Captions.say(self, ["No points. " + _miss(to_local(shoe.global_position)), "Close to the stake. One point.", "It leans on the stake. Two points.", "A ringer. Three points."][made] as String)
	if points.size() == 4:
		best = maxi(best, _sum())
	_show()


## Where a shoe lies, as seen from the line.
static func _miss(at: Vector3) -> String:
	var feet := maxi(roundi(maxf(absf(at.x), absf(at.z)) * 3.281), 1)
	var far := "1 foot" if feet == 1 else "%d feet" % feet
	if absf(at.z) >= absf(at.x):
		return "The shoe is %s %s the stake." % [far, "short of" if at.z > 0.0 else "past"]
	return "The shoe is %s to the %s of the stake." % [far, "right" if at.x > 0.0 else "left"]


func _sum() -> int:
	var total := 0
	for made: int in points:
		total += made
	return total


func _show() -> void:
	for i: int in 4:
		_pegs[i].visible = i < left
	_take.prompt = "Gather the horseshoes" if left == 0 or points.size() >= 4 else "Take a horseshoe"
	var marks := ""
	for i: int in 4:
		marks += (str(points[i]) if i < points.size() else "-") + ("   " if i < 3 else "")
	_chalk.text = "%s\nTotal  %d     Best  %d" % [marks, _sum(), best]
