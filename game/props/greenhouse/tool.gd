extends Prop
## A garden tool to pick up: the trowel, the gloves or the spade. The generated
## prop's own name says which.

const TITLES: Dictionary[String, String] = {"trowel": "Trowel", "gloves": "Gardening gloves", "spade": "Spade"}
const VERBS: Dictionary[String, String] = {"trowel": "Dig", "gloves": "Clap", "spade": "Dig"}
const SIZES: Dictionary[String, Vector3] = {"trowel": Vector3(0.1, 0.1, 0.35), "gloves": Vector3(0.22, 0.07, 0.3), "spade": Vector3(0.17, 1.1, 0.05)}
## Turned up one after another, then from the start again.
const FINDS: Array[String] = [
	"A teaspoon.", "A marble, green.", "A key marked 58. It fits nothing.", "Another teaspoon.", "A smaller spade.",
	"A note: \"Not here.\"", "A light switch. It is on.", "The first teaspoon again.", "A root. It moves over to make room.",
	"A subway token.", "A note: \"Warmer.\"", "Nothing. Very old nothing.",
]
const SOFT: Array[String] = ["soil", "sand", "moss", "gravel", "2a1f18", "dirt"]
const MOST_HOLES := 8

var kind := ""

var _handle: Interactable
var _holes: Array[Node3D] = []


func _ready() -> void:
	kind = Ironwork.kind_of(self).trim_prefix("greenhouse_")
	if not TITLES.has(kind):
		kind = "trowel"
	var size := SIZES[kind]
	_handle = handle("Take the " + kind, size.max(Vector3.ONE * 0.12), Vector3(0, size.y / 2.0, 0), _take)


func _take(player: Player) -> void:
	var model := Ironwork.model_in(self)
	if model == null:
		return
	var held := Held.new(StringName("greenhouse_" + kind), TITLES[kind], SIZES[kind])
	held.verb = VERBS[kind]
	held.on_use = _clap if kind == "gloves" else _dig
	model.get_parent().remove_child(model)
	model.owner = null
	held.add_child(model)
	match kind:
		"trowel":
			held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.25, 0)), Vector3(0.2, -0.24, -0.42))
			model.rotation = Vector3(0, PI, 0)
		"gloves":
			held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.2, 0)), Vector3(0.17, -0.24, -0.46))
		"spade":
			held.pose = Transform3D(Basis(Quaternion(Vector3.UP, Vector3(0.36, 0.5, 0.75).normalized())), Vector3(0.0, -0.62, -1.1))
			model.rotation = Vector3(0, 0.3, 0)
	_handle.enabled = false
	Hands.of(player).take(held)


func _clap(player: Player) -> void:
	Sounds.play(player, "greenhouse_clap", Vector3(0, 1.3, -0.4), -6.0, randf_range(0.92, 1.08))
	var dust := Ironwork.puffs(player.camera, Vector3(0.12, -0.12, -0.5), 14, 1.4, 0.12, Color(0.6, 0.5, 0.4, 0.25))
	dust.one_shot = true
	dust.explosiveness = 1.0
	var how := dust.process_material as ParticleProcessMaterial
	how.spread = 180.0
	how.initial_velocity_max = 0.15
	how.gravity = Vector3(0, -0.05, 0)
	dust.finished.connect(dust.queue_free)
	dust.restart()


## Digs where the player looks, if the ground is soft.
func _dig(player: Player) -> void:
	var from := player.camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - player.camera.global_basis.z * Player.REACH, 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.7:
		Captions.say(player, "Point it at the ground. It knows the rest.")
		return
	if not is_soft(hit.collider as Node):
		Sounds.play(player, "greenhouse_clink", Vector3(0, 0.1, -0.6), -8.0)
		Captions.say(player, "Too hard. Try some soil.")
		return
	var garden := Garden.of(player)
	var dug := int(garden.value(&"dug", 0))
	garden.put(&"dug", dug + 1)
	Sounds.play(player, "greenhouse_dig", Vector3(0, 0.1, -0.6), -4.0, randf_range(0.92, 1.08))
	Captions.say(player, FINDS[dug % FINDS.size()])
	_leave_hole(hit.position)


## True if any part of a solid thing is soil, sand, moss or gravel.
static func is_soft(ground: Node) -> bool:
	if ground == null:
		return false
	for node: Node in ground.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for i: int in (mesh.get_surface_count() if mesh != null else 0):
			var material := mesh.surface_get_material(i)
			if material != null and SOFT.any(func(word: String) -> bool: return material.resource_name.contains(word)):
				return true
	return false


## A small heap that stays until the player leaves the floor.
func _leave_hole(at: Vector3) -> void:
	if not is_inside_tree():
		return
	var small := 1.0 if kind == "spade" else 0.5
	var heap := Flora.new(_holes.size() + 5)
	for i: int in 9:
		var way := Vector3(heap.vary(0, 0.09), 0.0, heap.vary(0, 0.09)) * small
		heap.blob(way, Vector3(0.05, 0.028, 0.05) * small * heap.vary(1.0, 0.4), heap.shade(Color("35271e"), 0.2), 4, 7)
	var mound := part(heap.mesh(Flora.material(0.03, 0.0, 0.0)), Vector3.ZERO)
	mound.global_position = at
	_holes.append(mound)
	if _holes.size() > MOST_HOLES:
		(_holes.pop_front() as Node3D).queue_free()
