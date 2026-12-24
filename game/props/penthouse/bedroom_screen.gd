extends PenthouseRoom
## A dressing screen of three panels that folds flat.

const PANEL := Vector2(0.62, 1.78)

var _wings: Array[Node3D] = []
var _solids: Array[CollisionShape3D] = []


func _ready() -> void:
	remember()
	_panel(self, 0.0)
	for side: float in [-1.0, 1.0]:
		var wing := pivot(Vector3(side * PANEL.x / 2.0, 0, 0))
		_panel(wing, side * PANEL.x / 2.0)
		_wings.append(wing)
		Blocks.add_shape(self, "Wing%d" % _wings.size(), Vector3(0.5, PANEL.y, 0.4), Vector3(side * (PANEL.x / 2.0 + 0.27), PANEL.y / 2.0, 0.17))
		_solids.append(get_child(get_child_count() - 1) as CollisionShape3D)
	Blocks.add_shape(self, "Middle", Vector3(PANEL.x, PANEL.y, 0.05), Vector3(0, PANEL.y / 2.0, 0))
	var one := Moving.new()
	one.node = _wings[0]
	one.property = ^"rotation:y"
	one.title = "the screen"
	one.shut_at = -2.95
	one.open_at = -0.62
	one.seconds = 0.8
	one.open_sound = S + "drawer_open"
	one.shut_sound = S + "drawer_open"
	one.handle = handle("", Vector3(PANEL.x, 1.5, 0.12), Vector3(0, 1.0, 0), func(_player: Player) -> void: move(one, not one.is_open))
	one.changed = func(now: bool, instant: bool) -> void:
		one.handle.prompt = "Fold the screen" if now else "Unfold the screen"
		var goal := 0.62 if now else 2.95
		if instant:
			_wings[1].rotation.y = goal
		else:
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(_wings[1], "rotation:y", goal, 0.8)
		for solid: CollisionShape3D in _solids:
			solid.set_deferred(&"disabled", not now)
	moving.append(one)
	move(one, true, true)


func _panel(home: Node3D, x: float) -> void:
	var made := pivot(Vector3(x, 0, 0), home)
	var wide := PANEL.x - 0.01
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.035, PANEL.y, 0.03), 0.006, Vector3(side * (wide / 2.0 - 0.0175), PANEL.y / 2.0, 0), "pent_walnut", made)
	for y: float in [0.13, 0.62, PANEL.y - 0.03]:
		rounded(Vector3(wide - 0.06, 0.04, 0.026), 0.006, Vector3(0, y, 0), "pent_walnut", made)
	box(Vector3(wide - 0.06, 1.1, 0.008), Vector3(0, 1.18, 0), "pent_cream", made)
	box(Vector3(wide - 0.06, 0.46, 0.008), Vector3(0, 0.375, 0), "pent_velvet", made)
	for face: float in [-1.0, 1.0]: # Fans climbing the cloth.
		for row: int in 3:
			var foot := Vector3(0, 0.66 + row * 0.35, face * 0.006)
			for i: int in 7:
				var angle := (i - 3) * 0.42
				var ray := box(Vector3(0.004, 0.23, 0.002), foot + Vector3(sin(angle), cos(angle), 0) * 0.135, "pent_brass", made)
				ray.rotation.z = -angle
			var bow: Array[Vector3] = []
			for i: int in 13:
				var angle := (i - 6) * 0.225
				bow.append(foot + Vector3(sin(angle), cos(angle), 0) * 0.252)
			tube(bow, 0.003, "pent_brass", made)
	merge_parts(made)
