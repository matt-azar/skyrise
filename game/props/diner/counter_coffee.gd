class_name DinerCounterCoffee
extends Prop
## The coffee urn, and two pots on their warmers. A pot goes along to the counter and
## the booths, to fill whatever cup is turned up.

const POT := &"diner_pot"
const CUPS := 6
const SPOUT := Vector3(0, 0.145, 0.105)
const UNDER := Vector3(0, 0.014, 0.13)
const DRAW_SECONDS := 1.8
const WARMERS: Array[Vector3] = [Vector3(0.31, 0.08, -0.1), Vector3(0.31, 0.08, 0.1)]

## Cups in each pot, or -1 where the pot is out.
var pots: Array = [6, 4]

var _looks: Array[Node3D] = []
var _uses: Array[Interactable] = []
var _tap: Interactable
var _cup: DinerCounterGlass
var _stream: MeshInstance3D
var _lever: Node3D
var _flow: AudioStreamPlayer3D
var _drawn := -1.0 # Seconds so far, or -1 when nothing runs.


func _ready() -> void:
	remember()
	_lever = pivot(SPOUT + Vector3(0, 0.045, -0.01))
	part(DinerCounterMesh.once("urn lever", func(mesh: DinerCounterMesh) -> void:
		mesh.cylinder(0.004, 0.04, Vector3(0, 0.02, 0), "chrome", Vector3.ZERO, 8)
		mesh.ball(Vector3(0.018, 0.026, 0.018), Vector3(0, 0.048, 0), "#17191d r0.3")), Vector3.ZERO, _lever)
	_stream = cylinder(0.0035, 1.0, Vector3.ZERO, "#2a1006 r0.1")
	_stream.hide()
	_flow = loop("loop_diner_counter_pour", SPOUT, -10.0, 8.0)
	_tap = handle("Draw a coffee", Vector3(0.24, 0.34, 0.2), Vector3(0, 0.2, 0.12), _use_urn)
	for i: int in WARMERS.size():
		_looks.append(pivot(WARMERS[i]))
		_uses.append(handle("", Vector3(0.17, 0.2 if i == 0 else 0.16, 0.18), WARMERS[i] + Vector3(0, 0.13 if i == 0 else 0.08, 0), _use_warmer.bind(i)))
	DinerHopNear.watch(self, 3.0, _describe)
	set_process(false)
	_show()


func capture() -> Array:
	return pots.duplicate()


func restore(state: Variant) -> void:
	for i: int in pots.size():
		pots[i] = int((state as Array)[i])
	_show()


static func pot(cups: int, fresh := 1.0) -> Held:
	var held := Held.new(POT, "Pot of coffee", Vector3(0.17, 0.18, 0.17))
	held.data = {"cups": cups, "fresh": fresh}
	held.pose = Transform3D(Basis.from_euler(Vector3(0.12, -2.2, 0)), Vector3(0.2, -0.36, -0.52))
	held.mass = 0.8
	show_pot(held, cups)
	return held


static func show_pot(root: Node3D, cups: int) -> void:
	for child: Node in root.get_children():
		child.free()
	root.add_child(_pot_part("pot coffee %d" % cups, func(mesh: DinerCounterMesh) -> void:
		if cups > 0:
			var high := 0.012 + 0.078 * cups / CUPS
			var outline: Array[Vector2] = [Vector2(0, 0.004)]
			for at: Vector2 in [Vector2(0.056, 0.004), Vector2(0.071, 0.022), Vector2(0.0755, 0.05), Vector2(0.069, 0.078)] as Array[Vector2]:
				if at.y < high - 0.002:
					outline.append(at)
			outline.append(Vector2(_belly(high), high))
			outline.append(Vector2(0, high))
			mesh.lathe(outline, Vector3.ZERO, "#1c0a04 r0.08", Vector3.ZERO, 24)))
	root.add_child(_pot_part("pot", func(mesh: DinerCounterMesh) -> void:
		mesh.tube([Vector3(0.056, 0.125, 0), Vector3(0.1, 0.135, 0), Vector3(0.118, 0.11, 0), Vector3(0.112, 0.06, 0), Vector3(0.1, 0.04, 0)], 0.009, "#17191d r0.35", 10)
		mesh.lathe([Vector2(0.05, 0.104), Vector2(0.053, 0.106), Vector2(0.053, 0.13), Vector2(0.05, 0.132)], Vector3.ZERO, "chrome", Vector3.ZERO, 24)
		mesh.lathe([Vector2(0.056, 0.148), Vector2(0.06, 0.15), Vector2(0.058, 0.156), Vector2(0.03, 0.162), Vector2(0, 0.163)], Vector3.ZERO, "#17191d r0.35", Vector3.ZERO, 24)
		mesh.add(Shapes.lathe(PackedVector2Array([Vector2(0.058, 0), Vector2(0.074, 0.02), Vector2(0.079, 0.05), Vector2(0.072, 0.08), Vector2(0.05, 0.106), Vector2(0.05, 0.13), Vector2(0.058, 0.15)]), null, 24), Vector3.ZERO, "glass")))
	Blocks.light_from_probes(root)


static func _belly(high: float) -> float:
	return 0.0755 * sqrt(maxf(1.0 - pow((high - 0.05) / 0.078, 2.0), 0.05))


static func _pot_part(id: String, build: Callable) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = DinerCounterMesh.once(id, build)
	return node


## Pours a cup from the pot in the player's hands. False if it is empty.
static func pour_from(held: Held, by: Prop, at: Vector3) -> bool:
	if int(held.data.cups) <= 0:
		Captions.say(by, "The pot is empty. Fill it at the urn.")
		return false
	held.data.cups = int(held.data.cups) - 1
	show_pot(held, int(held.data.cups))
	by.sound("diner_counter_pour", at, -8.0)
	return true


func _describe(player: Player) -> void:
	var held := Hands.of(player).item
	var has_pot := held != null and held.id == POT
	for i: int in pots.size():
		DinerHopStand.enable(_uses[i], "Put the pot back" if has_pot and int(pots[i]) < 0 else "Take the pot" if held == null and int(pots[i]) >= 0 else "")
	if _drawn >= 0.0:
		return
	_tap.prompt = "Take the coffee" if _cup != null else "Fill the pot" if has_pot else "Refill the cup" if _is_empty_cup(held) else "Draw a coffee"


func _is_empty_cup(held: Held) -> bool:
	return held is DinerDish and held.data.get("item", "") == "coffee" and int(held.data.get("bites", 0)) > 0


func _use_warmer(player: Player, i: int) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == POT and int(pots[i]) < 0:
		pots[i] = int(hands.item.data.cups)
		hands.discard()
	elif hands.item == null and int(pots[i]) >= 0:
		hands.take(pot(int(pots[i])))
		pots[i] = -1
	sound("diner_counter_set", WARMERS[i], -10.0, 0.8)
	_show()
	_describe(player)


func _use_urn(player: Player) -> void:
	if _drawn >= 0.0:
		return
	var hands := Hands.of(player)
	if _cup != null:
		_cup.queue_free()
		_cup = null
		hands.take(DinerDish.new({"item": "coffee", "quality": 1.0}))
		sound("diner_counter_set", UNDER, -12.0, 1.1)
		var diner := Diner.of(self)
		if diner != null:
			diner.tell(&"cooked", {"item": "coffee", "quality": 1.0})
	elif hands.item != null and hands.item.id == POT:
		hands.item.data.cups = CUPS
		show_pot(hands.item, CUPS)
		sound("diner_counter_pour", SPOUT, -6.0, 0.8)
	elif _is_empty_cup(hands.item):
		hands.item.data.erase("bites")
		hands.item.data.erase("eaten")
		(hands.item as DinerDish).show_it()
		hands.describe()
		sound("diner_counter_pour", SPOUT, -7.0)
		Captions.say(self, "The second cup is on the house.", 2.5)
	else:
		_cup = DinerCounterGlass.make({"glass": "cup", "layers": [["#1c0a04", 0.0, 0.0]]})
		_cup.position = UNDER
		add_child(_cup)
		sound("diner_counter_set", UNDER, -10.0)
		_drawn = 0.0
		_flow.play()
		_stream.show()
		create_tween().tween_property(_lever, "rotation:x", 0.7, 0.15)
		set_process(true)
	_describe(player)


func _process(delta: float) -> void:
	_drawn += delta
	_cup.made.layers[0][1] = 0.86 * minf(_drawn / DRAW_SECONDS, 1.0)
	_cup.refresh()
	var low := _cup.position.y + _cup.level()
	_stream.position = Vector3(SPOUT.x, (SPOUT.y + low) / 2.0, SPOUT.z)
	_stream.scale.y = SPOUT.y - low
	if _drawn >= DRAW_SECONDS:
		_drawn = -1.0
		_flow.stop()
		_stream.hide()
		create_tween().tween_property(_lever, "rotation:x", 0.0, 0.15)
		_tap.prompt = "Take the coffee"
		set_process(false)


func _show() -> void:
	for i: int in pots.size():
		_looks[i].visible = int(pots[i]) >= 0
		if int(pots[i]) >= 0:
			show_pot(_looks[i], int(pots[i]))
			_looks[i].rotation.y = -PI / 2.0 + 0.3 * i
