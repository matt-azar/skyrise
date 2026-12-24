class_name SpotterCard
extends Held
## The spotter's card: five by five animals to find. Using it stamps whatever
## animal the player is looking at. With nothing in view, it is held up to read.
##
## Animals are nodes in the group "sea_life" with `species`, `tank` and
## `positions()`, which gives places in the tank's own space. What has been
## found is kept in Facts, so every card shows the same.

const GROUP := &"sea_life"
const FACT := "aquarium.spotted."
const NAMELESS := "unnamed"
const SHEET := Vector2(0.17, 0.21)
const DOTS := Vector2(1020, 1260)
## Degrees from the center of view that still count, beside the animal's size.
const AIM := 6.0
const FARTHEST := 14.0
## These can be seen with the lights out.
const SHINES: Array[String] = ["moon_jelly", "sea_nettle", "comb_jelly", "anglerfish", "vampire_squid", "hatchetfish", "gulper_eel", "unnamed"]
const REST := Vector3(0.21, -0.25, -0.45)
const NEAR_EYE := Vector3(0, 0.0, -0.165)

var raised := false

var _paper: StandardMaterial3D
var _stamped := ""
var _put_down := 0.0
var _from := Vector3.ZERO


static func found(species: String) -> bool:
	return Facts.has(FACT + species)


## How many of the named animals have been found.
static func count() -> int:
	var total := 0
	for species: String in SeaLife.species():
		total += int(species != NAMELESS and found(species))
	return total


static func is_full() -> bool:
	return count() >= SeaLife.species().size() - 1


## The animal nearest the middle of a camera's view, as `species` and what is
## wrong with the view of it: "", "dark", "far" or "hidden". Empty if none.
static func look(camera: Camera3D) -> Dictionary:
	var eye := camera.global_position
	var ahead := -camera.global_basis.z
	var best := {}
	var best_score := INF
	for animal: Node in camera.get_tree().get_nodes_in_group(GROUP):
		var tank := animal.get(&"tank") as Tank
		var species := String(animal.get(&"species"))
		if tank == null or not SeaLife.species().has(species):
			continue
		var length := float(SeaLife.species()[species].length)
		var half := maxf(length, 0.05) * 0.4 if species != NAMELESS else 1.5
		var reach := clampf(2.6 / float(tank.facts.get("murk", 0.1)), 3.0, FARTHEST)
		var places: PackedVector3Array = animal.call(&"positions")
		for place: Vector3 in places:
			var way := tank.to_global(place) - eye
			var away := way.length()
			var off := rad_to_deg(ahead.angle_to(way)) - rad_to_deg(atan2(half, maxf(away, 0.05)))
			if off > AIM or away > reach * 2.0:
				continue
			var problem := ""
			if away > reach:
				problem = "far"
			elif _is_dark(tank, species):
				problem = "dark"
			var score := maxf(off, 0.0) + away * 0.15 + (0.0 if problem.is_empty() else 100.0) + (3.0 if found(species) else 0.0)
			if score >= best_score:
				continue
			if problem.is_empty() and not _in_sight(camera, tank, eye + way):
				problem = "hidden"
				score += 100.0
				if score >= best_score:
					continue
			best_score = score
			best = {"species": species, "problem": problem, "at": eye + way}
	return best


static func _is_dark(tank: Tank, species: String) -> bool:
	return tank.lights == &"off" and species not in SHINES


## Nothing solid in between. Glass does not count, nor do edges of the water.
static func _in_sight(camera: Camera3D, tank: Tank, at: Vector3) -> bool:
	var passed: Array[RID] = [tank.get_rid()]
	var player := camera.get_tree().get_first_node_in_group(&"player") as CollisionObject3D
	if player != null:
		passed.append(player.get_rid())
	for i: int in 6:
		var query := PhysicsRayQueryParameters3D.create(camera.global_position, at, 1, passed)
		var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return true
		var thing := hit.collider as Node
		if not (thing is Tank or thing.is_in_group(&"see_through") or String(thing.name).containsn("glass") \
				or tank.water.has_point(tank.to_local(hit.position))):
			return false
		passed.append(hit.rid)
	return true


func _init() -> void:
	super(&"spotter_card", "Spotter's card", Vector3(SHEET.x, 0.004, SHEET.y))
	verb = "Mark / Read"
	mass = 0.05
	on_use = use
	pose = Transform3D(Basis(Vector3.RIGHT, 1.05), REST)
	_paper = ShopPrint.paper(0.32)
	_paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	quad.size = SHEET
	quad.material = _paper
	var sheet := MeshInstance3D.new()
	sheet.mesh = quad
	sheet.rotation.x = -PI / 2.0
	sheet.position.y = 0.002
	add_child(sheet)


func _enter_tree() -> void:
	FloorManager.when_complete(_print)


func use(player: Player) -> void:
	if raised:
		_lower()
		return
	var seen := look(player.camera)
	if seen.is_empty():
		_raise(player)
		return
	var species: String = seen.species
	var facts: Dictionary = SeaLife.species()[species]
	match seen.problem:
		"far":
			Captions.say(self, "It is too far away.")
		"dark":
			Captions.say(self, "It is too dark.")
		"hidden":
			Captions.say(self, "Something is in the way.")
		_:
			if found(species):
				Captions.say(self, "This one is already marked." if species == NAMELESS else "%s. Already marked." % facts.name)
			else:
				mark(player, species)


func mark(player: Player, species: String) -> void:
	Facts.put(FACT + species, true, ["spotted"])
	_stamped = species
	_print()
	Sounds.play(player.camera, "aquarium_stamp", Vector3(0, -0.2, -0.3), -6.0)
	if species == NAMELESS:
		Captions.say(self, "25. It has no name on the card.")
	elif is_full():
		Captions.say(self, "%s. Your card is full. Show it at the desk." % SeaLife.species()[species].name, 6.0)
	else:
		Captions.say(self, "%d. %s" % [int(SeaLife.species()[species].number), SeaLife.species()[species].name])
	_raise(player)
	_put_down = 2.6


func _raise(player: Player) -> void:
	raised = true
	_put_down = 0.0
	_from = player.global_position
	verb = "Lower"
	Sounds.play(player.camera, "page", Vector3(0, -0.2, -0.3), -14.0, 1.1)
	Hands.of(player).describe()


func _lower() -> void:
	raised = false
	verb = "Mark / Read"
	var hands := get_parent() as Hands
	if hands != null:
		hands.describe()


func _process(delta: float) -> void:
	var hands := get_parent() as Hands
	if hands == null:
		if raised:
			_lower()
		return
	if raised:
		if _put_down > 0.0:
			_put_down -= delta
			if _put_down <= 0.0:
				_lower()
		elif _from.distance_to((get_tree().get_first_node_in_group(&"player") as Node3D).global_position) > 0.8:
			_lower()
	var wanted := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), NEAR_EYE) if raised else Transform3D(Basis(Vector3.RIGHT, 1.05), REST)
	if pose.is_equal_approx(wanted):
		return
	pose = pose.interpolate_with(wanted, 1.0 - exp(-11.0 * delta))
	basis = pose.basis


# --- The page ---

func _print() -> void:
	if is_inside_tree():
		ShopPrint.onto(_paper, ShopPrint.page(DOTS, Color("efe8d2"), _draw_page), self)


func _draw_page(on: Control) -> void:
	var ink := SeaPictures.INK
	on.draw_rect(Rect2(0, 0, DOTS.x, 128), ink)
	ShopPrint.write(on, "SPOTTER'S CARD", Vector2(44, 30), 62, Color("efe8d2"), "deco")
	ShopPrint.write(on, "%d of 24" % count(), Vector2(DOTS.x - 140, 42), 40, Color("d9b46a"), "sign", true)
	var animals := SeaLife.species()
	for species: String in animals:
		var number := int(animals[species].number)
		var cell := Rect2(30 + ((number - 1) % 5) * 194.0, 148 + ((number - 1) / 5) * 210.0, 184, 200)
		var has := found(species)
		on.draw_rect(cell, Color("e3dabd") if not has else Color("f7f2e2"))
		on.draw_rect(cell, ink if has else Color(ink, 0.35), false, 3.0 if has else 2.0)
		ShopPrint.write(on, str(number), cell.position + Vector2(9, 4), 24, Color(ink, 0.8))
		var picture := Rect2(cell.position + Vector2(22, 26), Vector2(140, 132))
		if species == NAMELESS:
			if has:
				SeaPictures.draw(on, species, picture)
			continue
		if not has:
			SeaPictures.draw(on, species, picture, Color("c9bf9f"))
			continue
		SeaPictures.draw(on, species, picture)
		var short := String(animals[species].name)
		var points := 21 if short.length() < 17 else 18
		ShopPrint.write(on, short, Vector2(cell.get_center().x, cell.end.y - 34), points, ink, "sign", true, 0.0)
		# A keeper's stamp, never quite straight.
		on.draw_set_transform(cell.position + Vector2(156, 30), 0.2 * sin(number * 2.1), Vector2.ONE)
		on.draw_arc(Vector2.ZERO, 18, 0, TAU, 28, Color("b0402c"), 3.5)
		on.draw_polyline(PackedVector2Array([Vector2(-8, 0), Vector2(-2, 7), Vector2(9, -8)]), Color("b0402c"), 4.5)
		on.draw_set_transform(Vector2.ZERO)
	ShopPrint.write(on, "Mark what you see. Full cards may be shown at the desk." , Vector2(DOTS.x / 2.0, 1212), 26, Color(ink, 0.8), "sign_light", true)
