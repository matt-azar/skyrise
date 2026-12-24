class_name RestDish
## The plates that leave the restaurant's kitchens. A course is plain data, so it can be
## saved: {"course": "sole", "quality": 0.9, "left": 1.0}. Whoever makes it may add more.
##
## Each course is drawn by game/props/restaurant/<room>/dish_<course>.gd, which has
##   static func draw(root: Node3D, data: Dictionary) -> void
## and adds the food only, from the plate's middle at 0.02 up, within 0.12 of it. `left`
## runs from 1 to 0 as it is eaten.

const PLATE := "#efeadd r0.22"
const RIM := "#1f6468 r0.35"
const GILT := "#b08a45 r0.34 m0.85"
const BITE := 0.34

static var _artists: Dictionary[String, GDScript] = {}


## A finished course to carry: `Hands.of(player).take(RestDish.held("sole", 0.9))`.
static func held(course: String, quality: float, more: Dictionary = {}) -> Held:
	var data := {"course": course, "quality": clampf(quality, 0.0, 1.0), "left": 1.0}
	data.merge(more, true)
	return held_from(data)


## The same from saved data. One with nothing left is a plate to wash up.
static func held_from(data: Dictionary) -> Held:
	var course := String(data.course)
	var finished := float(data.left) <= 0.0
	var made := Held.new("dirty_plate" if finished else "dish:" + course, "Empty plate" if finished else String(Personne.COURSES[course][0]), Vector3(0.28, 0.1, 0.28))
	made.pose = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0.12, -0.34, -0.55))
	made.data = data.duplicate(true)
	if not finished:
		made.verb = "Taste"
		made.on_use = func(_player: Player) -> void:
			made.data["left"] = maxf(float(made.data.left) - BITE, 0.0)
			Sounds.play(made, "bite", Vector3.ZERO, -8.0)
			Captions.say(made, taste(made.data))
			if float(made.data.left) < 0.05: # The last of it. The plate is left.
				made.data["left"] = 0.0
				var floor_node := Personne.of(made)
				if floor_node != null:
					floor_node.serve(String(made.data.course), float(made.data.quality))
				Hands.of(_player).discard()
				Hands.of(_player).take(held_from(made.data))
				return
			redraw(made)
	redraw(made)
	return made


## Draws the plate and what is on it as children of `root`, in place of what was there.
static func redraw(root: Node3D) -> void:
	for old: Node in root.get_children():
		if old.has_meta(&"dish"):
			old.free()
	var data: Dictionary = root.get("data")
	draw(root, data)


static func draw(root: Node3D, data: Dictionary) -> Node3D:
	var plate := Node3D.new()
	plate.set_meta(&"dish", true)
	root.add_child(plate)
	_turned(plate, [Vector2(0, 0), Vector2(0.075, 0), Vector2(0.09, 0.006), Vector2(0.136, 0.02), Vector2(0.137, 0.023), Vector2(0.088, 0.011), Vector2(0, 0.009)], PLATE)
	_turned(plate, [Vector2(0.121, 0.0195), Vector2(0.131, 0.0228)], RIM)
	if float(data.get("left", 1.0)) > 0.0:
		var artist := _artist(String(data.course))
		if artist != null:
			artist.call(&"draw", plate, data)
		else:
			var food := MeshInstance3D.new()
			food.mesh = Shapes.sphere(Vector3(0.09, 0.05, 0.07), Blocks.material("#b88a50 r0.6"))
			food.position.y = 0.03
			plate.add_child(food)
	Blocks.light_from_probes(plate)
	return plate


## One line about how it turned out.
static func taste(data: Dictionary) -> String:
	var artist := _artist(String(data.course))
	if artist != null and artist.has_method(&"taste"):
		return String(artist.call(&"taste", data))
	var quality := float(data.quality)
	return "Perfect. Somebody taught you well." if quality > 0.85 else "Very good. A little more care next time." if quality > 0.5 else "It is food. Nobody will complain."


static func _artist(course: String) -> GDScript:
	if not _artists.has(course):
		var path := "res://game/props/restaurant/%s/dish_%s.gd" % [Personne.COURSES[course][1], course]
		_artists[course] = load(path) as GDScript if ResourceLoader.exists(path) else null
	return _artists[course]


static func _turned(root: Node3D, outline: Array[Vector2], paint: String) -> void:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.lathe(PackedVector2Array(outline), Blocks.material(paint), 28)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(node)
