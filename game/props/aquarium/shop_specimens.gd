extends Prop
## A lit wall of jars. Their glass is one mesh, what is in them another. Four
## can be taken down, and one of those has the player's floor on its label.

const SHELVES: Array[float] = [0.84, 1.2, 1.56, 1.92]
const WIDE := 3.6
const LATIN: Array[String] = ["Amphioxus lanceolatus", "Echinocardium", "Nereis virens", "Syngnathus fuscus", "Teuthowenia", "Asterias forbesi", "Hippocampus erectus", "Corallium", "Loligo, eggs", "Gordius", "Aphrodita", "Ophiura", "Sepiola", "Salpa", "Phronima", "Caprella"]
const GRID := Vector2i(6, 8)
## Jars that can be taken: which one on the third shelf, the title, the words.
const LOOSE: Array[Array] = [[2, "Jar 57, seahorse", "It is a lined seahorse."], [5, "Jar 60, starfish", "It has six arms."], [8, "Jar 63, sea water", ""], [11, "Jar 66, squid", "It is a longfin squid."]]

var _labels: StandardMaterial3D
var _numbers: Array[String] = []


func _ready() -> void:
	var glass := ShopMesh.rough(0.55)
	var lids := ShopMesh.rough(0.5)
	var inside := ShopMesh.rough(0.42)
	var animals: Dictionary[String, Array] = {}
	var list: Array[Array] = []
	_labels = ShopPrint.paper(0.1)
	var random := RandomNumberGenerator.new()
	random.seed = 21
	var number := 0
	for shelf: int in 4:
		for i: int in 12:
			# Three bays of four, keeping off the uprights.
			var x := -WIDE / 2.0 + WIDE / 3.0 * (i / 4) + 0.17 + (i % 4) * 0.287
			var tall := random.randf_range(0.17, 0.27)
			var wide := random.randf_range(0.055, 0.085)
			number += 1
			var at := Vector3(x, SHELVES[shelf], -0.06 + random.randf_range(-0.015, 0.02))
			var loose := _loose_at(i) if shelf == 2 else -1
			if loose >= 0:
				var spot := pivot(at)
				spot.add_child(make_jar(loose, self))
				handle("Take down the jar", Vector3(0.16, 0.28, 0.18), Vector3(0, 0.13, 0), _take.bind(loose, spot), spot)
				continue
			var kind := random.randi() % 9
			_jar(glass, lids, at, wide, tall, random.randf())
			var turn := random.randf_range(-0.6, 0.6)
			var animal := _animal(kind, at, wide, tall, turn)
			if animal.is_empty():
				_specimen(inside, kind, at, wide, tall, turn)
			else:
				animals.get_or_add(animal[0], []).append(animal[1])
			var cell := _numbers.size() % (GRID.x * GRID.y)
			_numbers.append("%d\n%s" % [number + 23, LATIN[(kind * 3 + i) % LATIN.size()]])
			list.append([ShopKit.place(at + Vector3(0, tall * 0.3, wide + 0.0008)), Vector2(minf(wide * 1.05, 0.075), 0.042), _cell(cell)])
		await FloorManager.breathe(self)
	var pane := part(glass.commit(_glass()), Vector3.ZERO)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part(lids.commit(ShopMesh.finish(0.3, 0.5)), Vector3.ZERO)
	part(inside.commit(ShopMesh.finish(0.55)), Vector3.ZERO)
	for id: String in animals:
		var places: Array[Transform3D] = []
		places.assign(animals[id])
		add_child(Sculpted.crowd("aquarium_sea_things", id, places))
	part(ShopKit.sheets(list, _labels), Vector3.ZERO)
	ShopPrint.onto(_labels, ShopPrint.page(Vector2(GRID) * Vector2(170, 96), Color("e6dcc0"), func(on: Control) -> void:
		for i: int in _numbers.size():
			_draw_label(on, _numbers[i], Rect2(Vector2(_cell(i).position.x, _cell(i).position.y) * on.size, _cell(i).size * on.size))), self)
	ShopKit.hide_far(self)


func _loose_at(place: int) -> int:
	for i: int in LOOSE.size():
		if LOOSE[i][0] == place:
			return i
	return -1


static func _cell(i: int) -> Rect2:
	return Rect2(float(i % GRID.x) / GRID.x, float(i / GRID.x) / GRID.y, 1.0 / GRID.x, 1.0 / GRID.y)


static func _draw_label(on: Control, text: String, box_at: Rect2) -> void:
	on.draw_rect(box_at.grow(-4), Color("5a3a24"), false, 2.0)
	ShopPrint.write(on, text.get_slice("\n", 0), box_at.position + Vector2(box_at.size.x / 2.0, 8), roundi(box_at.size.y * 0.33), Color("3a2418"), "typed", true)
	ShopPrint.write(on, text.get_slice("\n", 1), box_at.position + Vector2(box_at.size.x / 2.0, box_at.size.y * 0.46), roundi(box_at.size.y * 0.21), Color("3a2418"), "serif", true, box_at.size.x - 14)


static func _glass() -> StandardMaterial3D:
	var made := ShopMesh.finish(0.04, 0.0).duplicate() as StandardMaterial3D
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return made


## One jar, spirit and glass together, so it is a single see-through layer.
static func _jar(glass: ShopMesh, lids: ShopMesh, at: Vector3, wide: float, tall: float, hue: float) -> void:
	var spirit := Color("d9d89a").lerp(Color("a8cfc0"), hue)
	spirit.a = 0.3
	glass.turned([Vector2(wide * 0.92, 0.002), Vector2(wide, 0.01), Vector2(wide, tall * 0.86), Vector2(wide * 0.8, tall * 0.93), Vector2(wide * 0.8, tall * 0.96)], at, spirit, 16)
	lids.turned([Vector2(wide * 0.86, 0), Vector2(wide * 0.9, 0.004), Vector2(wide * 0.9, 0.018), Vector2(wide * 0.5, 0.026), Vector2(0, 0.028)], at + Vector3(0, tall * 0.95, 0), Color("8a6a3a") if hue < 0.6 else Color("2a2a28"), 16)


## The animals that tools/assets/sea_things.py shapes: which one, and where it hangs in its jar.
static func _animal(kind: int, at: Vector3, wide: float, tall: float, turn: float) -> Array:
	var middle := at + Vector3(0, tall * 0.45, 0)
	var face := Basis(Vector3.UP, turn)
	var down := face * Basis(Vector3.RIGHT, PI / 2.0) # Head down.
	match kind:
		0: return ["small_fish", Transform3D(down * Basis.from_scale(Vector3.ONE * tall * 5.4), middle)]
		2: return ["squid", Transform3D(down * Basis.from_scale(Vector3.ONE * tall * 4.6), middle)]
		3: return ["sea_star", Transform3D(face * Basis.from_scale(Vector3.ONE * wide * 10.6), middle)]
		4: return ["seahorse", Transform3D(face, middle)]
		7: return ["crab", Transform3D(face * Basis.from_scale(Vector3.ONE * wide * 13.0), middle)]
	return []


static func _specimen(mesh: ShopMesh, kind: int, at: Vector3, wide: float, tall: float, turn: float) -> void:
	var pink := Color("d9a890")
	match kind:
		1: # Something long, coiled.
			var path: Array[Vector3] = []
			var girths: Array[Vector2] = []
			for i: int in 22:
				var angle := i * 0.75 + turn
				path.append(at + Vector3(cos(angle) * wide * 0.6, 0.02 + tall * 0.03 * i, sin(angle) * wide * 0.6))
				girths.append(Vector2.ONE * 0.0055 * sin((i + 1) / 23.0 * PI) + Vector2.ONE * 0.001)
			mesh.limb(path, girths, pink, 6)
		5: # A branch of coral.
			for i: int in 7:
				var way := Vector3(sin(i * 2.4) * 0.6, 1.0, cos(i * 2.4) * 0.5).normalized()
				var from := at + Vector3(0, 0.008 + i * tall * 0.055, 0)
				mesh.limb([from, from + way * tall * 0.17, from + way * tall * 0.27 + Vector3(0, tall * 0.06, 0)], [Vector2.ONE * 0.007, Vector2.ONE * 0.0045, Vector2.ONE * 0.0025] as Array[Vector2], Color("d8705c"), 5)
			mesh.rod([at + Vector3(0, 0.004, 0), at + Vector3(0, tall * 0.55, 0)], 0.006, Color("d8705c"), 6)
		6: # Eggs, a great many.
			for i: int in 15:
				var angle := i * 2.4
				var off := wide * 0.62 * sqrt(fmod(i * 0.37, 1.0))
				mesh.ball(Vector3.ONE * 0.02, at + Vector3(cos(angle) * off, 0.014 + 0.012 * (i / 4), sin(angle) * off), Color("efe2c4") if i != 7 else Color("8a9a94"), Vector3.ZERO, 6)
		8: # Weed, standing up.
			for i: int in 5:
				var way := Vector3(sin(i * 1.26), 0, cos(i * 1.26)) * wide * 0.4
				mesh.limb([at + way * 0.3 + Vector3(0, 0.006, 0), at + way + Vector3(0, tall * 0.3, 0), at + way * 0.4 + Vector3(0, tall * 0.55, 0), at + way * 1.2 + Vector3(0, tall * 0.78, 0)], [Vector2(0.002, 0.001), Vector2(0.008, 0.0012), Vector2(0.007, 0.0012), Vector2(0.001, 0.001)] as Array[Vector2], Color("5a6a34"), 4)


## A jar to hold. The third is the one with this floor's number.
static func make_jar(which: int, home: Node) -> Node3D:
	var root := Node3D.new()
	var glass := ShopMesh.new()
	var lids := ShopMesh.new()
	var inside := ShopMesh.new()
	_jar(glass, lids, Vector3.ZERO, 0.062, 0.21, 0.3 * which)
	if which != 2:
		var animal := _animal([4, 3, 0, 2][which], Vector3.ZERO, 0.062, 0.21, 0.2)
		var body := MeshInstance3D.new()
		body.mesh = Sculpted.mesh("aquarium_sea_things", animal[0])
		body.transform = animal[1]
		body.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		root.add_child(body)
		if which == 1: # One arm too many.
			inside.limb([Vector3(0, 0.0945, 0), Vector3(0.012, 0.062, 0.012), Vector3(0.03, 0.05, 0.024)], [Vector2(0.01, 0.006), Vector2(0.007, 0.005), Vector2(0.002, 0.002)] as Array[Vector2], Color("c98a5a"), 6)
	else:
		inside.turned([Vector2(0.058, 0.004), Vector2(0.05, 0.012), Vector2(0.02, 0.009), Vector2(0, 0.013)], Vector3.ZERO, Color("cdbb8c"), 14) # Only sand.
	var meshes: Array[ArrayMesh] = [lids.commit(ShopMesh.finish(0.3, 0.5)), glass.commit(_glass())]
	if which in [1, 2]:
		meshes.push_front(inside.commit(ShopMesh.finish(0.55)))
	for made: ArrayMesh in meshes:
		var node := MeshInstance3D.new()
		node.mesh = made
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		root.add_child(node)
	var paper := ShopPrint.paper(0.15)
	var label := ShopKit.sheet(Vector2(0.072, 0.045), paper)
	label.position = Vector3(0, 0.055, 0.0626)
	root.add_child(label)
	var floors := FloorManager.containing(home)
	var text: String = ["57\nHippocampus erectus", "60\nAsterias, five arms", "Level %d\nCollected today" % (floors.level if floors != null else 5), "66\nLoligo pealeii"][which]
	ShopPrint.onto(paper, ShopPrint.page(Vector2(288, 180), Color("e6dcc0"), func(on: Control) -> void: _draw_label(on, text, Rect2(0, 0, 288, 180))), home)
	return root


func _take(player: Player, which: int, spot: Node3D) -> void:
	var held := Held.new(&"specimen_jar", LOOSE[which][1] if which != 2 else "Jar of sea water", Vector3(0.13, 0.23, 0.13))
	held.precious = true
	var jar := make_jar(which, self)
	held.add_child(jar)
	held.mass = 0.8
	held.pose = Transform3D(Basis(Vector3.UP, -0.15), Vector3(0.13, -0.28, -0.4))
	held.verb = "Look closer"
	var close := false
	held.data = {"close": close}
	held.on_use = func(by: Player) -> void:
		held.data.close = not bool(held.data.close)
		held.verb = "Lower" if held.data.close else "Look closer"
		var to := Vector3(0.0, -0.1, -0.24) if held.data.close else Vector3(0.13, -0.28, -0.4)
		held.create_tween().set_trans(Tween.TRANS_SINE).tween_property(held, "pose:origin", to, 0.35)
		jar.create_tween().set_trans(Tween.TRANS_SINE).tween_property(jar, "rotation:y", 0.5 if held.data.close else 0.0, 1.6)
		if held.data.close:
			var words_here: String = LOOSE[which][2]
			if which == 2:
				words_here = "There is a little sand at the bottom."
			Captions.say(held, words_here)
		Hands.of(by).describe()
	spot.hide()
	(spot.get_child(1) as Interactable).enabled = false
	sound("aquarium_token", spot.position, -20.0, 0.5)
	Hands.of(player).take(held)
