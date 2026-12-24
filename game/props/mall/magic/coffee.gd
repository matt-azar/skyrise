extends Prop
## Office coffee. It has been on since the building opened.

const Kit := preload("res://game/props/mall/magic/kit.gd")

var _stream: MeshInstance3D
var _pot: Node3D
var _cup: Node3D
var _lamp: MeshInstance3D
var _pour: Interactable
var _busy := false
var _ready_cup := false


func _ready() -> void:
	var join := Kit.Join.new()
	join.rounded(Vector3(0.24, 0.04, 0.3), 0.012, Vector3(0, 0.02, 0), "#1d1f24 r0.4")
	join.rounded(Vector3(0.24, 0.36, 0.11), 0.015, Vector3(0, 0.2, -0.095), "#e2bda4 r0.4")
	join.rounded(Vector3(0.24, 0.1, 0.27), 0.015, Vector3(0, 0.36, -0.015), "#e2bda4 r0.4")
	join.cylinder(0.07, 0.006, Vector3(0, 0.043, 0.05), "#3a3c44 r0.3 m0.6")
	part(join.done(), Vector3.ZERO)
	words("BREW-O-MAT", 0.022, Vector3(0, 0.37, 0.122), Color("4a2246"), "round")
	_lamp = ball(0.007, Vector3(0.09, 0.34, 0.121), "#ff6030 g2")
	_cup = pivot(Vector3(0, 0.046, 0.05))
	part(_cup_mesh(false), Vector3.ZERO, _cup)
	_stream = cylinder(0.0035, 0.22, Vector3(0, 0.2, 0.05), "#2a1408 r0.1")
	_stream.visible = false
	_pour = handle("Pour a coffee", Vector3(0.28, 0.44, 0.34), Vector3(0, 0.2, 0), _use)


func _use(player: Player) -> void:
	if _busy:
		return
	if _ready_cup:
		_ready_cup = false
		_pour.prompt = "Pour a coffee"
		Hands.of(player).take(_coffee())
		_cup.get_child(0).set(&"mesh", _cup_mesh(false))
		sound("mall_magic_cup", Vector3.ZERO, -14.0, 1.6)
		return
	_busy = true
	sound("switch", Vector3(0, 0.3, 0.1), -10.0)
	sound("mall_magic_coffee", Vector3(0, 0.2, 0.1), -8.0)
	_stream.visible = true
	await get_tree().create_timer(3.2, false).timeout
	_stream.visible = false
	_cup.get_child(0).set(&"mesh", _cup_mesh(true))
	_ready_cup = true
	_pour.prompt = "Take the coffee"
	_busy = false


static func _cup_mesh(full: bool) -> ArrayMesh:
	var join := Kit.Join.new()
	join.lathe([Vector2(0.0, 0.002), Vector2(0.027, 0.002), Vector2(0.036, 0.09), Vector2(0.038, 0.092)], Vector3.ZERO, "#fbf6ea r0.6")
	join.lathe([Vector2(0.0285, 0.03), Vector2(0.0338, 0.062)], Vector3.ZERO, "#d86c9c r0.6")
	if full:
		join.cylinder(0.034, 0.002, Vector3(0, 0.08, 0), "#2a1408 r0.08")
	return join.done()


func _coffee() -> Held:
	var held := Held.new(&"mall_coffee", "Office coffee", Vector3(0.08, 0.1, 0.08))
	part(_cup_mesh(true), Vector3.ZERO, held)
	held.verb = "Sip"
	held.data.sips = 0
	held.on_use = func(user: Player) -> void:
		var sips := int(held.data.sips) + 1
		held.data.sips = sips
		if sips > 4:
			return
		Sounds.play(held, "slurp", Vector3.ZERO, -8.0)
		Captions.say(held, ["Hot. That is the best thing about it.", "It remembers other cups.", "You are now more awake than the building.", "Grounds. The last word."][sips - 1])
		if sips == 4:
			held.title = "Empty cup"
			held.verb = ""
			(held.get_child(0) as MeshInstance3D).mesh = _cup_mesh(false)
			Hands.of(user).describe()
	return held
