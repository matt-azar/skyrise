class_name LullBooth
## What the machines of the recording booth share: the discs the player has cut, what one
## looks like, and what goes on its label.
##
## A disc is a dictionary, saved with the club:
##   id     0 for the one that was here already
##   title  what the player wrote on it
##   tune   the band's tune
##   takes  what the player played on it, by part, and the horns if they had a riff to play
##   mine   the parts the player had
##   mix    [[second, part, volume in decibels], ...] as the desk was ridden
##   from, to  the seconds of the tune that were cut

const MOST := 8
const RADIUS := 0.15
const THICK := 0.0024
const CUT := Vector2(0.143, 0.066) # Radii where the music starts, and where it would end.
const OUT := &"lull_disc_out"
const HELD := "lull_disc:"
const LONGEST_TITLE := 26
## The disc in the rack that nobody labeled.
const UNLABELED: Dictionary = {"id": 0, "title": "", "tune": "the_lull", "takes": {}, "mix": [], "from": 0.0, "to": 0.0, "extra": true}

## Kept here when there is no club, such as in a test of one prop.
static var _alone: Dictionary = {}


static func memory(node: Node) -> Dictionary:
	var club := Lull.of(node)
	if club == null:
		return _alone
	return club.memory.get_or_add("booth", {}) as Dictionary


## The player's discs, oldest first.
static func discs(node: Node) -> Array:
	return memory(node).get_or_add("discs", []) as Array


static func is_full(node: Node) -> bool:
	return discs(node).size() >= MOST


## Puts a new disc on the list and gives it its number.
static func keep(node: Node, disc: Dictionary) -> void:
	var kept := memory(node)
	var number := int(kept.get("last", 0)) + 1
	kept["last"] = number
	disc["id"] = number
	discs(node).append(disc)


static func scrap(node: Node, id: int) -> void:
	var all := discs(node)
	for i: int in range(all.size() - 1, -1, -1):
		if int((all[i] as Dictionary).id) == id:
			all.remove_at(i)


static func find(node: Node, id: int) -> Dictionary:
	if id == 0:
		return UNLABELED
	for disc: Dictionary in discs(node):
		if int(disc.id) == id:
			return disc
	for master: Dictionary in LullBoothMasters.every() if id > 100 else []:
		if int(master.id) == id:
			return LullBoothMasters.disc_of(master)
	return {}


## True while the disc is in someone's hands, on a machine or lying about.
static func is_out(from: Node, id: int) -> bool:
	for node: Node in from.get_tree().get_nodes_in_group(OUT):
		if int(node.get_meta(&"disc", -1)) == id and not node.is_queued_for_deletion():
			return true
	return false


## The disc someone carries, or an empty dictionary.
static func of_held(held: Held) -> Dictionary:
	return held.data if held != null and String(held.id).begins_with(HELD) else {}


static func tune_title(node: Node, tune: String) -> String:
	var band := LullBand.of(node)
	var found := String(band.about(tune).get("title", "")) if band != null else ""
	return found if not found.is_empty() else tune.replace("_", " ").capitalize()


## The parts the player played on a disc, in the band's order.
static func played(disc: Dictionary) -> Array[StringName]:
	var made: Array[StringName] = []
	if disc.has("mine"): # The horns may also play the player's riff, which isn't sitting in.
		for part: String in disc.mine:
			made.append(StringName(part))
		return made
	var takes: Dictionary = disc.get("takes", {})
	for part: StringName in LullBand.PARTS:
		if not (takes.get(String(part), takes.get(part, [])) as Array).is_empty():
			made.append(part)
	return made


## True if every chair on the disc was the player's.
static func is_all_theirs(disc: Dictionary) -> bool:
	return played(disc).size() == LullBand.PARTS.size()


## A disc lying flat, label up. The origin is the middle of its underside.
static func model(node: Node, disc: Dictionary) -> Node3D:
	var made := Node3D.new()
	made.name = "Disc"
	var lacquer := lacquer_of(disc)
	_add(made, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(RADIUS - 0.001, 0), Vector2(RADIUS, THICK / 2.0), Vector2(RADIUS - 0.001, THICK), Vector2(0, THICK)]),
			lacquer, 64), Vector3.ZERO).name = "Lacquer"
	if not disc.is_empty():
		made.set_meta(&"disc", int(disc.id))
		made.add_to_group(OUT)
		put_label(node, made, disc)
	else: # A blank shows its aluminum in the middle.
		_add(made, Blocks.cylinder_mesh(Vector3(0.012, 0.001, 0.012), "#c9ccd0 r0.3 m0.9"), Vector3(0, THICK, 0))
	return made


static func lacquer_of(disc: Dictionary) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/jazz_club/booth/disc.gdshader")
	made.set_shader_parameter(&"edge", RADIUS)
	if not disc.is_empty():
		made.set_shader_parameter(&"cut_from", CUT.x)
		made.set_shader_parameter(&"cut_to", CUT.y)
		if is_all_theirs(disc):
			made.set_shader_parameter(&"tint", Color("6b4a16"))
	return made


## Pastes a label on, or a new one over the old.
static func put_label(node: Node, model_: Node3D, disc: Dictionary) -> void:
	for old: String in ["Label", "Sheet"]:
		var there := model_.get_node_or_null(old)
		if there != null:
			model_.remove_child(there)
			there.queue_free()
	var page := LullBoothLabel.new()
	page.title = String(disc.get("title", ""))
	page.tune = tune_title(node, String(disc.get("tune", "")))
	page.number = int(disc.get("id", 0))
	page.credit = credit(disc)
	page.gold = is_all_theirs(disc)
	var sheet := SubViewport.new()
	sheet.name = "Sheet"
	sheet.size = Vector2i.ONE * LullBoothLabel.PIXELS
	sheet.disable_3d = true
	sheet.transparent_bg = true
	sheet.add_child(page)
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	model_.add_child(sheet)
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.8
	paper.albedo_texture = sheet.get_texture()
	paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.104
	quad.orientation = PlaneMesh.FACE_Y
	quad.material = paper
	_add(model_, quad, Vector3(0, THICK + 0.0006, 0)).name = "Label"


## Who is on it, as the label says it.
static func credit(disc: Dictionary) -> String:
	if int(disc.get("id", 0)) == 0:
		return ""
	var mine := played(disc)
	if mine.size() == LullBand.PARTS.size():
		return "Every chair: you"
	if mine.is_empty():
		return "The house band"
	if mine.size() > 3:
		return "You on %d chairs" % mine.size()
	return "With you on " + ", ".join(mine.map(func(part: StringName) -> String: return String(part)))


## A disc to carry. Gramophones know it by its id, "lull_disc:" and a number. `data` has the
## tune and takes that LullRecord needs, and LullBoothPlayback plays it with its levels too.
static func held(node: Node, disc: Dictionary) -> Held:
	var title := String(disc.title)
	var made := Held.new(StringName(HELD + str(int(disc.id))), title if not title.is_empty() else "Disc with no label", Vector3(RADIUS * 2, 0.006, RADIUS * 2))
	made.data = disc
	made.mass = 0.3
	made.set_meta(&"disc", int(disc.id))
	made.add_to_group(OUT)
	var flat := model(node, disc)
	made.add_child(flat)
	made.pose = Transform3D(Basis(Vector3.UP, -0.2) * Basis(Vector3.RIGHT, deg_to_rad(66.0)), Vector3(0.24, -0.18, -0.52))
	return made


static func _add(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node
