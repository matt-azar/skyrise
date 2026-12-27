extends "res://game/props/mall/video/shop.gd"
## A rack of game cartridges to rent. Every one of them is dusty.

const SIZE := Vector3(0.12, 0.13, 0.024)
const ALL: Array[Dictionary] = [
	{"id": "mall_rat", "title": "Mall Rat", "color": "#c85a8c", "own": true},
	{"id": "tape_jump", "title": "Tape Jump", "color": "#1f8a86", "own": true},
	{"id": "moth_hour", "title": "Moth Hour", "color": "#5638a8", "own": false},
	{"id": "dead_orbit", "title": "Dead Orbit", "color": "#0c5a34", "own": false},
	{"id": "night_watch", "title": "Night Watch", "color": "#28508a", "own": false},
	{"id": "slippery_slope", "title": "Slippery Slope", "color": "#6ab0d0", "own": false},
]

var _taken: Array = []
var _shown: Array[Node3D] = []


static func about(id: String) -> Dictionary:
	for one: Dictionary in ALL:
		if one.id == id:
			return one
	return ALL[0]


static func title(id: String) -> String:
	return about(id).title


static func game(id: String) -> ArcadeGame:
	if about(id).own:
		return (load("res://game/props/mall/video/games/%s.gd" % id) as GDScript).new() as ArcadeGame
	return ArcadeMachines.make_game(id)


static func build(parent: Node3D, id: String) -> void:
	var one := about(id)
	Blocks.add_mesh(parent, "Shell", Blocks.rounded_mesh(SIZE, 0.006, "#4a4c54 r0.5"), Vector3(0, SIZE.y / 2.0, 0))
	Blocks.add_mesh(parent, "Label", Blocks.box_mesh(Vector3(0.096, 0.078, 0.002), String(one.color) + " r0.4"), Vector3(0, 0.08, 0.0125))
	var words_of := Label3D.new()
	words_of.text = String(one.title).to_upper().replace(" ", "\n")
	words_of.font = Lettering.font("bold")
	words_of.font_size = 64
	words_of.pixel_size = 0.00036
	words_of.line_spacing = -14
	words_of.outline_size = 0
	words_of.position = Vector3(0, 0.08, 0.0142)
	parent.add_child(words_of)


static func hold(id: String) -> Held:
	var held := Held.new(StringName("cart:" + id), title(id), Vector3(0.12, 0.13, 0.03))
	build(held, id)
	held.pose = Transform3D(Basis(Vector3.UP, -0.3), Vector3(0.18, -0.24, -0.42))
	held.data = {"cart": id, "clean": false}
	held.verb = "Blow on it"
	held.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "mall_v_blow", Vector3(0, -0.05, -0.3), -6.0, randf_range(0.95, 1.1))
		held.data["clean"] = true
		Captions.say(player, "The contacts are clean.")
		var tween := held.create_tween()
		tween.tween_property(held, "rotation:x", 0.5, 0.15)
		tween.tween_property(held, "rotation:x", 0.0, 0.3)
	return held


func _ready() -> void:
	for i: int in ALL.size():
		var spot := pivot(Vector3((i % 3 - 1) * 0.17, 0.98 if i < 3 else 0.72, 0.09))
		spot.rotation.x = -0.15
		build(spot, ALL[i].id)
		for piece: Node in spot.get_children():
			if piece is MeshInstance3D:
				(piece as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		weld(spot)
		_shown.append(spot)
		var take := handle("Take " + String(ALL[i].title), Vector3(0.15, 0.17, 0.08), spot.position + Vector3(0, 0.07, 0.03), func(player: Player) -> void:
			sound("mall_v_cart", spot.position, -12.0, 1.3)
			Hands.of(player).take(hold(ALL[i].id)))
		var kept := KeptPlace.make(take, [spot], "cart:" + String(ALL[i].id))
		kept.elsewhere = func() -> bool: return get_tree().get_nodes_in_group(&"mall_console").any(func(console: Node) -> bool: return console.get(&"inside") == ALL[i].id)
		take.add_child(kept)
