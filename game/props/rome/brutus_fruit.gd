class_name RomeBrutusFruit
extends Prop
## Windfalls in the grass, or fruit in a bowl. There are as many again when nobody has
## looked for a while.

const BITES := 4

@export var fruit := "pear"
## Where each lies, from the prop's origin.
@export var spots: Array = [[0, 0, 0]]
@export var upright := false

var _fruit: Array[Node3D] = []
var _handles: Array[Interactable] = []


## The fruit itself, standing on `at`.
static func add(to: Node3D, of: String, at := Vector3.ZERO) -> MeshInstance3D:
	var body := MeshInstance3D.new()
	body.mesh = RomeFinds.mesh("pear_green" if of == "pear" else "apple_red")
	body.position = at
	body.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	to.add_child(body)
	return body


## Puts one in the player's hands.
static func give(player: Player, of: String) -> Held:
	var held := Held.new(StringName(of), of.capitalize(), Vector3(0.075, 0.09, 0.075))
	held.verb = "Eat"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.4, -0.15)), Vector3(0.17, -0.2, -0.42))
	var body := add(held, of)
	held.data["bites"] = 0
	held.on_use = func(eater: Player) -> void:
		held.data["bites"] = int(held.data["bites"]) + 1
		Sounds.play(eater, "bite", Vector3(0, 1.5, -0.2), -8.0, randf_range(0.9, 1.1))
		if int(held.data["bites"]) >= BITES:
			Hands.of(eater).discard()
			Captions.say(eater, "The pear is hard. Pears are ripe in August." if of == "pear" else "The apple is sour.", 3.0)
			return
		body.scale = Vector3(1.0 - 0.17 * int(held.data["bites"]), 1.0 - 0.1 * int(held.data["bites"]), 1.0 - 0.06 * int(held.data["bites"]))
		body.position.x = 0.007 * int(held.data["bites"])
	Hands.of(player).take(held)
	return held


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(name)
	for spot: Array in spots:
		var at := Vector3(spot[0], spot[1], spot[2])
		var one := pivot(at)
		var body := add(one, fruit)
		body.rotation = Vector3(0, dice.randf() * TAU, 0)
		if not upright:
			body.position.y = 0.034
			body.rotation = Vector3(1.75, dice.randf() * TAU, 0)
		_fruit.append(one)
		_handles.append(handle("Take the " + fruit if upright else "Pick up the " + fruit, Vector3(0.15, 0.13, 0.15), at + Vector3(0, 0.05, 0), _take.bind(_fruit.size() - 1)))


func _take(player: Player, i: int) -> void:
	give(player, fruit)
	_put(i, false)
	sound("rustle", _fruit[i].position, -14.0, 1.2)
	await get_tree().create_timer(25.0, false).timeout
	var rome := Rome.of(self)
	if rome != null:
		rome.when_unseen(self, _fruit[i].position, _put.bind(i, true))


func _put(i: int, now: bool) -> void:
	_fruit[i].visible = now
	RomeBrutusModels.allow(_handles[i], now)
