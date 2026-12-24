class_name KitchenProp
extends Prop
## Shared by the kitchen's furniture: doors and drawers that open, places that
## hold something to take, and work that stops while nobody is near.

const SPEED := 0.4

## Doors and drawers by id.
var leaves: Dictionary[String, Leaf] = {}
var near := false


## A door or drawer, and what stands behind it.
class Leaf:
	var id: String
	var title: String
	var kind: String
	var move: Node3D
	var handle: Interactable
	var open := false
	var places: Array[Place] = []
	var tween: Tween
	var opened := Callable()


## Somewhere one thing stands. Things can be taken and the same kind put back.
class Place:
	var id: String
	var stand: Node3D
	var held: Held
	var handle: Interactable
	var taken := false


## Calls `_process` only while the player is this close. Scripts that work on
## their own, such as a microwave, say so in `_busy`.
func watch(reach := 3.2, at := Vector3(0, 1, 0)) -> void:
	set_process(false)
	var area := Area3D.new()
	area.name = "Near"
	area.collision_layer = 0
	area.collision_mask = 4 # The player's layer.
	area.position = at
	var shape := CollisionShape3D.new()
	var ball_shape := SphereShape3D.new()
	ball_shape.radius = reach
	shape.shape = ball_shape
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			near = true
			_near_changed()
			wake())
	area.body_exited.connect(func(body: Node3D) -> void:
		if body is Player:
			near = false
			_near_changed()
			wake())


func wake() -> void:
	set_process(near or _busy())


func _busy() -> bool:
	return false


func _near_changed() -> void:
	pass


func _process(_delta: float) -> void:
	for leaf: Leaf in leaves.values():
		if leaf.open:
			for place: Place in leaf.places:
				_describe_place(place)


# Doors and drawers

## A front that opens. `kind` is where its hinge is: left, right or drop, or it
## is a drawer. `middle` is the middle of the closed front.
func leaf(id: String, title: String, kind: String, size: Vector3, middle: Vector3, material: String, grip := Vector2(0, 0.3), key := "") -> Leaf:
	var made := Leaf.new()
	made.id = id
	made.title = title
	made.kind = kind
	var hinge := middle
	match kind:
		"left":
			hinge.x -= size.x / 2.0
		"right":
			hinge.x += size.x / 2.0
		"drop":
			hinge.y -= size.y / 2.0
	made.move = pivot(hinge)
	made.move.name = "Leaf_" + id
	var center := middle - hinge
	if not material.is_empty(): # Otherwise the script adds its own look.
		var look := Kitchen.model("leaf/%s%s%s%s" % [kind, size, material, key], func(root: Node3D) -> void:
			Kitchen.soft_box(root, size, 0.004, Vector3.ZERO, material)
			var out := size.z / 2.0
			if grip.y <= 0.0:
				return
			var bar: Array[Vector3]
			if kind in ["left", "right"]:
				var x := (size.x / 2.0 - 0.045) * (1.0 if kind == "left" else -1.0)
				var y := grip.x
				bar = [Vector3(x, y - grip.y / 2.0, out), Vector3(x, y - grip.y / 2.0, out + 0.024), Vector3(x, y + grip.y / 2.0, out + 0.024), Vector3(x, y + grip.y / 2.0, out)]
			else:
				var y := size.y / 2.0 - grip.x
				bar = [Vector3(-grip.y / 2.0, y, out), Vector3(-grip.y / 2.0, y, out + 0.024), Vector3(grip.y / 2.0, y, out + 0.024), Vector3(grip.y / 2.0, y, out)]
			Kitchen.pipe(root, bar, 0.0055, "chrome"))
		look.position = center
		made.move.add_child(look)
	made.handle = handle("Open " + title, Vector3(size.x, size.y, size.z + 0.05), center, _toggle.bind(made), made.move)
	leaves[id] = made
	return made


func _toggle(_player: Player, made: Leaf) -> void:
	set_open(made.id, not made.open)


func set_open(id: String, now: bool, instant := false) -> void:
	var made := leaves[id]
	made.open = now
	made.handle.prompt = ("Close " if now else "Open ") + made.title
	if now:
		for place: Place in made.places:
			_stock(place)
			place.stand.show()
			place.handle.enabled = not place.taken
	if made.opened.is_valid():
		made.opened.call(now)
	var path := NodePath("rotation:y")
	var goal := 0.0
	match made.kind:
		"left":
			goal = -1.85 if now else 0.0
		"right":
			goal = 1.85 if now else 0.0
		"drop":
			path = ^"rotation:x"
			goal = 1.5 if now else 0.0
		"drawer":
			path = ^"position:z"
			var start: float = made.move.get_meta(&"start", made.move.position.z)
			made.move.set_meta(&"start", start)
			goal = start + (0.36 if now else 0.0)
	if made.tween != null:
		made.tween.kill()
	if instant:
		made.move.set_indexed(path, goal)
		if not now:
			_shut(made)
		return
	_swing_sound(made, now)
	made.tween = create_tween()
	made.tween.tween_property(made.move, path, goal, SPEED).set_trans(Tween.TRANS_SINE)
	if not now:
		made.tween.tween_callback(_shut.bind(made))


func _swing_sound(made: Leaf, now: bool) -> void:
	if made.kind == "drawer":
		sound("drawer", made.move.position, -9.0, 1.05 if now else 0.9)
	else:
		sound("cupboard_open" if now else "cupboard_close", made.move.position, -9.0, randf_range(0.95, 1.05))


## Hides what cannot be seen. An empty shelf is full the next time it is opened,
## though nobody is ever seen filling it.
func _shut(made: Leaf) -> void:
	var left := made.places.any(func(place: Place) -> bool: return not place.taken)
	for place: Place in made.places:
		place.stand.hide()
		place.handle.enabled = false
		if not left:
			place.taken = false


# Places

func place(made: Leaf, id: String, at: Vector3, turn := 0.0, parent: Node3D = self) -> Place:
	var spot := Place.new()
	spot.id = id
	spot.stand = pivot(at, parent)
	spot.stand.rotation.y = turn
	spot.stand.hide()
	spot.handle = handle("", Vector3.ONE * 0.05, Vector3.ZERO, func(player: Player) -> void: _use_place(spot, player), spot.stand)
	spot.handle.enabled = false
	made.places.append(spot)
	return spot


func _stock(spot: Place) -> void:
	if spot.taken or spot.held != null:
		return
	spot.held = Kitchen.make(spot.id)
	spot.stand.add_child(spot.held)
	_fit(spot)


func _fit(spot: Place) -> void:
	var size := spot.held.size
	var shape := spot.handle.get_child(0) as CollisionShape3D
	(shape.shape as BoxShape3D).size = size.max(Vector3.ONE * 0.05)
	shape.position.y = size.y / 2.0
	Blocks.light_from_probes(spot.held)
	spot.held.transform = Transform3D.IDENTITY
	spot.handle.prompt = "Take " + spot.held.title.to_lower()


func _use_place(spot: Place, player: Player) -> void:
	var hands := Hands.of(player)
	if not spot.taken:
		var held := spot.held
		spot.held = null
		spot.taken = true
		spot.stand.remove_child(held)
		hands.take(held)
		sound("clink" if held is KitchenCup else "rustle", to_local(spot.stand.global_position), -14.0, randf_range(0.95, 1.1))
	elif _belongs(spot, hands.item):
		spot.held = hands.give()
		spot.taken = false
		spot.stand.add_child(spot.held)
		_fit(spot)
		sound("clink" if spot.held is KitchenCup else "rustle", to_local(spot.stand.global_position), -12.0, 0.9)
	_describe_place(spot)


## Only the same kind of thing goes back, and not half eaten.
func _belongs(spot: Place, held: Held) -> bool:
	if held == null or String(held.id) != spot.id:
		return false
	if held is KitchenFood:
		return held.data.bites == int((held as KitchenFood).spec.get("bites", 4))
	return not held is KitchenCup or (held as KitchenCup).level() <= 0.0


func _describe_place(spot: Place) -> void:
	if not spot.taken:
		spot.handle.enabled = true
		spot.handle.prompt = "Take " + spot.held.title.to_lower() if spot.held != null else ""
		return
	var held := Hands.carried(self)
	spot.handle.enabled = _belongs(spot, held)
	if spot.handle.enabled:
		spot.handle.prompt = "Put back " + held.title.to_lower()


# Memory

func capture_leaves() -> Dictionary:
	var open := []
	var taken := {}
	for made: Leaf in leaves.values():
		if made.open:
			open.append(made.id)
		var gone := []
		for i: int in made.places.size():
			if made.places[i].taken:
				gone.append(i)
		if not gone.is_empty():
			taken[made.id] = gone
	return {"open": open, "taken": taken}


func restore_leaves(state: Dictionary) -> void:
	var taken: Dictionary = state.get("taken", {})
	for made: Leaf in leaves.values():
		for i: int in made.places.size():
			var spot := made.places[i]
			spot.taken = (taken.get(made.id, []) as Array).any(func(gone: Variant) -> bool: return int(gone) == i)
			if spot.taken and spot.held != null:
				spot.held.queue_free()
				spot.held = null
		set_open(made.id, made.id in state.get("open", []), true)
