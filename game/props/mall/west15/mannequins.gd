extends Prop
## Marlowe's mannequins. They never move while anybody can see them.

const Stock := preload("res://game/props/mall/west15/stock.gd")
const TICK := 0.2
const NEAR := 30.0
const ELBOW_ROOM := 1.9
## Name, title, and places to stand: x, height, z, and the way it faces in degrees.
const CAST: Array[Array] = [
	["june", "the raincoat", [Vector4(-10.95, 0.32, -2.9, 90)]],
	["roy", "the overcoat", [Vector4(-10.95, 0.32, 8.1, 90)]],
	["bea", "the shirt", [Vector4(-10.95, 0.32, 13.1, 90)]],
	["vera", "the dress", [Vector4(-15.05, 0.42, 0.25, 20)]],
	["hugh", "the suit", [Vector4(-14.1, 0.42, 0.8, 60)]],
	["ada", "the sweater", [Vector4(-14.25, 0.42, -0.3, 80), Vector4(-16.7, 0, 5.3, -95), Vector4(-13.0, 0, -2.3, 178),
		Vector4(-19.2, 0, 8.2, -90), Vector4(-13.2, 0, 7.2, -60), Vector4(-18.0, 0, 11.7, 10), Vector4(-15.9, 0, -2.5, 185)]],
]
const BEHIND_THE_TILL := Vector4(-19.0, 0, 4.7, 90)
const HUSBAND_CHAIR := Vector4(-19.32, 0, -1.9, 90)
const REMARKS: Array[String] = [
	"Better.", "It was straight already.", "Good cloth. Cold hands.", "A pin comes loose. You put it back.",
	"The label says one size.", "There is a movie ticket in the pocket. Tonight's.",
]


class Figure:
	var id := ""
	var title := ""
	var spots: Array = []
	var poses := 0
	var pose := 0
	var spot := Vector4.ZERO
	var body: AnimatableBody3D
	var skin: MeshInstance3D
	var hat: MeshInstance3D
	var hat_id := ""
	var handle: Interactable
	var was_seen := false
	var unseen := 0.0
	var patience := 4.0


var figures: Array[Figure] = []
## How often one of them has changed while nobody looked.
var changes := 0
var red_shoes := false

var _heads: Dictionary = {}
var _clock := 0.0
var _hats: Array[String] = []
var _called := false
var _said := 0


func _ready() -> void:
	remember()
	add_to_group(Stock.FOLK)
	_heads = Building.read_json("res://data/mall_west15_heads.json")
	for info: Array in CAST:
		var figure := Figure.new()
		figure.id = info[0]
		figure.title = info[1]
		figure.spots = info[2]
		while _heads.has("mannequin_%s_%d" % [figure.id, figure.poses]):
			figure.poses += 1
		figure.body = AnimatableBody3D.new()
		figure.body.name = figure.id.capitalize()
		figure.body.sync_to_physics = false
		add_child(figure.body)
		Blocks.add_shape(figure.body, "Shape", Vector3(0.42, 1.75, 0.32), Vector3(0, 0.88, 0))
		figure.skin = part(null, Vector3.ZERO, figure.body)
		figure.hat = part(null, Vector3.ZERO, figure.body)
		figure.handle = handle("Straighten " + figure.title, Vector3(0.5, 0.7, 0.45), Vector3(0, 1.35, 0), _touched.bind(figure), figure.body)
		figures.append(figure)
		_place(figure, 0, figure.spots[0])


func capture() -> Variant:
	var state := {}
	for figure: Figure in figures:
		state[figure.id] = [figure.pose, figure.spot.x, figure.spot.y, figure.spot.z, figure.spot.w, figure.hat_id]
	return state


func restore(state: Variant) -> void:
	for figure: Figure in figures:
		var kept: Array = (state as Dictionary).get(figure.id, [])
		if kept.size() == 6:
			figure.hat_id = kept[5]
			_place(figure, int(kept[0]), Vector4(kept[1], kept[2], kept[3], kept[4]))


## A hat somebody tried and did not take. One of them has wanted it all along.
func offer_hat(id: String) -> void:
	_hats.append(id)


func wants_hat(id: String) -> bool:
	return id in _hats or figures.any(func(figure: Figure) -> bool: return figure.hat_id == id)


## The bell on the counter. Somebody will be with you shortly.
func call_to_till() -> void:
	_called = true


func wear_red(now: bool) -> void:
	red_shoes = now


## Perfume in the air near one of them.
func sprayed(at: Vector3) -> void:
	for figure: Figure in figures:
		if figure.body.global_position.distance_to(at - Vector3.UP * 1.5) < 1.7:
			Captions.say(self, "The mannequin holds very still.")
			return


func _process(delta: float) -> void:
	_clock += delta
	if _clock < TICK:
		return
	var passed := _clock
	_clock = 0.0
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(global_position + Vector3(-15, 1, 5)) > NEAR:
		return
	var eyes: Array[Camera3D] = [camera]
	for node: Node in get_tree().get_nodes_in_group(Stock.EYES):
		if (node as Camera3D).get_viewport().get(&"render_target_update_mode") != SubViewport.UPDATE_DISABLED:
			eyes.append(node as Camera3D)
	var carrying := Hands.has(self, "hat")
	for figure: Figure in figures:
		figure.handle.prompt = "Give it the hat" if carrying else ("Take the hat back" if not figure.hat_id.is_empty() else "Straighten " + figure.title)
		if _is_seen(figure.spot, eyes):
			figure.was_seen = true
			figure.unseen = 0.0
			continue
		figure.unseen += passed
		var due := figure.was_seen and figure.unseen > figure.patience
		if figure.id == "ada" and figure.unseen > 0.5 and (_called or red_shoes != bool(figure.skin.get_meta(&"red", false))):
			due = true
		if not _hats.is_empty() and figure.hat_id.is_empty() and figure.unseen > 1.0:
			due = true
		if due and _is_clear(figure.spot, camera):
			_change(figure, eyes, camera)


func _change(figure: Figure, eyes: Array[Camera3D], camera: Camera3D) -> void:
	var spot := figure.spot
	if figure.spots.size() > 1:
		var choices := figure.spots.duplicate()
		choices.append(HUSBAND_CHAIR)
		if _called:
			choices = [BEHIND_THE_TILL]
		choices.shuffle()
		for choice: Vector4 in choices:
			if choice != figure.spot and _is_clear(choice, camera) and not _is_seen(choice, eyes):
				spot = choice
				break
		if _called and spot == BEHIND_THE_TILL:
			_called = false
	elif figure.id in ["vera", "hugh"]: # On the platform they turn a little toward the last customer.
		var home: Vector4 = figure.spots[0]
		var way := camera.global_position - (global_position + Vector3(home.x, home.y, home.z))
		spot.w = home.w + clampf(rad_to_deg(angle_difference(deg_to_rad(home.w), atan2(way.x, way.z))), -40.0, 40.0)
	if figure.hat_id.is_empty() and not _hats.is_empty():
		figure.hat_id = _hats.pop_front()
	_place(figure, (figure.pose + 1 + randi() % maxi(figure.poses - 1, 1)) % figure.poses, spot)
	figure.was_seen = false
	figure.unseen = 0.0
	figure.patience = randf_range(2.5, 9.0)
	changes += 1


func _place(figure: Figure, pose: int, spot: Vector4) -> void:
	figure.pose = pose
	figure.spot = spot
	var key := "mannequin_%s_%d" % [figure.id, pose]
	if spot == HUSBAND_CHAIR:
		key = "mannequin_ada_sit"
	figure.body.position = Vector3(spot.x, spot.y, spot.z)
	figure.body.rotation.y = deg_to_rad(spot.w)
	figure.skin.mesh = Stock.mesh(key)
	if figure.id == "ada":
		figure.skin.set_meta(&"red", red_shoes)
		for i: int in figure.skin.mesh.get_surface_count():
			var paint := figure.skin.mesh.surface_get_material(i) as BaseMaterial3D
			var soles := absf(paint.roughness - 0.24) < 0.005
			figure.skin.set_surface_override_material(i, Blocks.material("#c01c34 r0.15" if red_shoes else "#1d1f24 r0.24") if soles else null)
	var head: Array = _heads[key]
	figure.hat.mesh = null if figure.hat_id.is_empty() else Stock.mesh("hat_" + figure.hat_id)
	figure.hat.position = Vector3(head[0], head[1], head[2])
	figure.hat.rotation = Vector3(-0.08, deg_to_rad(head[3]), 0)


func _touched(player: Player, figure: Figure) -> void:
	if Hands.has(self, "hat"):
		var old := figure.hat_id
		figure.hat_id = String(Hands.carried(self).data.hat)
		Hands.of(player).discard()
		if not old.is_empty():
			Hands.of(player).take(Stock.hat(old))
		_place(figure, figure.pose, figure.spot)
		sound("museum_cloth", figure.body.position + Vector3.UP * 1.6, -10.0, 1.1)
		Captions.say(self, "It suits the mannequin more than it suited you.")
	elif not figure.hat_id.is_empty():
		Hands.of(player).take(Stock.hat(figure.hat_id))
		figure.hat_id = ""
		_place(figure, figure.pose, figure.spot)
		sound("museum_cloth", figure.body.position + Vector3.UP * 1.6, -10.0, 1.2)
	else:
		sound("museum_cloth", figure.body.position + Vector3.UP * 1.3, -14.0)
		Captions.say(self, REMARKS[_said % REMARKS.size()])
		_said += 1


## Whether any part of someone standing there could be in view. Walls don't
## count, so the answer errs toward yes.
func _is_seen(spot: Vector4, eyes: Array[Camera3D]) -> bool:
	var at := global_position + Vector3(spot.x, spot.y, spot.z)
	for eye: Camera3D in eyes:
		var across := eye.global_basis.x * 0.5
		for up: float in [0.05, 0.9, 1.9]:
			for side: Vector3 in [Vector3.ZERO, across, -across]:
				if eye.is_position_in_frustum(at + Vector3.UP * up + side):
					return true
	return false


func _is_clear(spot: Vector4, camera: Camera3D) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var away := global_position + Vector3(spot.x, 0, spot.z) - (player.global_position if player != null else camera.global_position)
	return Vector2(away.x, away.z).length() > ELBOW_ROOM
