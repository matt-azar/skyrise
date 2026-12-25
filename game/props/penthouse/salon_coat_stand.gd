extends Prop
## Two coats and a hat that visitors left. They can be worn, carried off and
## hung up again.

## By the item's id: the hook, and what hangs from it.
var _hung: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}


func _ready() -> void:
	_hang("coat_green", "Green coat", 0.0, "#22382f r0.95")
	_hang("coat_camel", "Camel coat", PI, "#6e5233 r0.95")
	var hat := pivot(Vector3(0, 1.76, 0.21))
	_hat(hat).rotation = Vector3(0.75, 0, 0.1)
	_offer("hat", "Hat", hat, Vector3(0.3, 0.2, 0.26), Vector3(0, 0.02, 0.03))


func _process(_delta: float) -> void:
	for id: String in _handles:
		var out := not _hung[id].visible
		_handles[id].enabled = not out or Hands.has(self, id)


func _hang(id: String, title: String, turn: float, cloth: String) -> void:
	var hook := pivot(Vector3(cos(turn) * 0.2, 1.62, sin(turn) * 0.2))
	hook.rotation.y = PI / 2.0 - turn
	_coat(hook, cloth)
	_offer(id, title, hook, Vector3(0.42, 1.2, 0.2), Vector3(0, -0.55, 0.04))


func _offer(id: String, title: String, at: Node3D, size: Vector3, middle: Vector3) -> void:
	_hung[id] = at
	_handles[id] = handle("Take the " + title.to_lower(), size, at.position + at.basis * middle, func(player: Player) -> void:
		if _hung[id].visible:
			_hung[id].hide()
			_handles[id].prompt = "Hang up the " + title.to_lower()
			Hands.of(player).take(_carried(id, title))
		elif Hands.has(self, id):
			Hands.of(player).discard()
			_hung[id].show()
			_handles[id].prompt = "Take the " + title.to_lower()
		sound("step_soft_2", at.position, -8.0, 1.3))
	_handles[id].rotation = at.rotation


func _carried(id: String, title: String) -> Held:
	var item := Held.new(id, title, Vector3(0.4, 0.12, 0.3))
	item.verb = "Put on"
	var is_hat := id == "hat"
	var cloth := "#22382f r0.95" if id == "coat_green" else "#6e5233 r0.95"
	var held := pivot(Vector3.ZERO, item)
	var worn := pivot(Vector3.ZERO, item)
	var hand := Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.24, -0.34, -0.6))
	var body := Transform3D.IDENTITY
	if is_hat:
		_hat(held)
		# From inside, only the front of the brim shows.
		_hat(worn)
		body = Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 0.125, -0.07))
	else:
		for i: int in 3: # Folded over an arm.
			rounded(Vector3(0.36 - i * 0.03, 0.035, 0.26), 0.016, Vector3(0, 0.02 + i * 0.032, i * 0.006), cloth, held)
		for side: float in [-1.0, 1.0]: # Two lapels, at the bottom of the view.
			var lapel := part(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.17, 0.2), Vector2(0.1, 0.25), Vector2(0.05, 0.21), Vector2(0.075, 0.17)]), 0.012, Blocks.material(cloth)), Vector3(side * 0.05, -0.43, -0.4), worn)
			lapel.scale.x = side
			lapel.rotation.x = -0.6
	worn.hide()
	item.pose = hand
	item.on_use = func(player: Player) -> void:
		var on := not worn.visible
		worn.visible = on
		held.visible = not on
		item.pose = body if on else hand
		item.transform = item.pose
		item.verb = "Take off" if on else "Put on"
		Hands.of(player).describe()
		Sounds.play(player.camera, "step_soft_4", Vector3(0, -0.3, -0.2), -10.0, 1.4)
		if on and not item.data.has("searched"):
			item.data["searched"] = true
			if id == "coat_green":
				Captions.say(player, "It fits. There are two theater stubs in the pocket: row A, seats 1 and 2.")
			elif id == "coat_camel":
				Captions.say(player, "It is a little large.")
	return item


## A long coat on a hook, hanging from its collar.
func _coat(root: Node3D, cloth: String) -> void:
	var felt := Blocks.material(cloth)
	var body := PackedVector2Array([Vector2(0.2, -1.14), Vector2(0.215, -1.1), Vector2(0.175, -0.72), Vector2(0.15, -0.5),
			Vector2(0.165, -0.3), Vector2(0.18, -0.17), Vector2(0.16, -0.115), Vector2(0.1, -0.075), Vector2(0.055, -0.05), Vector2(0.05, 0.0)])
	part(Shapes.lathe(body, felt, 20, Vector2(1.0, 0.42)), Vector3(0, 0, 0.03), root)
	for side: float in [-1.0, 1.0]:
		var sleeve := PackedVector2Array([Vector2(0, -0.68), Vector2(0.05, -0.68), Vector2(0.052, -0.6), Vector2(0.05, -0.35), Vector2(0.062, -0.08), Vector2(0.04, -0.01), Vector2(0, 0.0)])
		var arm := part(Shapes.lathe(sleeve, felt, 12, Vector2(0.9, 1.0)), Vector3(side * 0.155, -0.11, 0.035), root)
		arm.rotation = Vector3(-0.06, 0, side * 0.12)
		cylinder(0.052, 0.012, Vector3(0, -0.6, 0), "#1a1410 r0.6", arm)
		var lapel := part(Shapes.prism(PackedVector2Array([Vector2(0, -0.34), Vector2(side * 0.085, -0.13), Vector2(side * 0.06, -0.11), Vector2(side * 0.085, -0.085), Vector2(side * 0.04, -0.03), Vector2(0, -0.08)]), 0.01, felt), Vector3(side * 0.004, 0, 0.1), root)
		lapel.rotation = Vector3(-0.06, side * 0.2, 0)
		var pocket := rounded(Vector3(0.1, 0.035, 0.01), 0.004, Vector3(side * 0.095, -0.66, 0.092), cloth, root)
		pocket.rotation = Vector3(-0.09, side * 0.4, 0)
	box(Vector3(0.004, 0.76, 0.004), Vector3(0.012, -0.73, 0.11), "#14100e r0.9", root).rotation.x = -0.045
	for i: int in 3:
		cylinder(0.012, 0.008, Vector3(-0.012, -0.4 - i * 0.14, 0.1 + i * 0.006), "#1a1410 r0.4", root).rotation.x = PI / 2.0


## A soft felt hat, its brim at the origin.
func _hat(root: Node3D) -> Node3D:
	var hat := pivot(Vector3.ZERO, root)
	var felt := Blocks.material("#2a2624 r0.95")
	var crown := PackedVector2Array([Vector2(0.165, 0.012), Vector2(0.155, 0.002), Vector2(0.1, 0.0), Vector2(0.098, 0.03), Vector2(0.09, 0.09), Vector2(0.075, 0.118), Vector2(0.03, 0.112), Vector2(0, 0.098)])
	part(Shapes.lathe(crown, felt, 28, Vector2(0.9, 1.08)), Vector3.ZERO, hat)
	var under := PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.1, 0.0), Vector2(0.155, -0.002), Vector2(0.165, 0.01)])
	part(Shapes.lathe(under, felt, 28, Vector2(0.9, 1.08)), Vector3.ZERO, hat).scale.y = 0.99
	part(Shapes.lathe(PackedVector2Array([Vector2(0.1015, 0.004), Vector2(0.0995, 0.034)]), Blocks.material("#6d2f1a r0.7"), 28, Vector2(0.9, 1.08)), Vector3.ZERO, hat)
	return hat
