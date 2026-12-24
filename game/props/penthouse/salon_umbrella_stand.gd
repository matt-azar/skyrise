extends Prop
## Umbrellas for guests. It has not rained inside yet.

const COLORS: Array[String] = ["#14181a r0.8", "#1f4034 r0.8", "#6d2f1a r0.8"]

var _left: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	for i: int in 3:
		var umbrella := pivot(Vector3(-0.07 + i * 0.07, 0.09, -0.02 + (i % 2) * 0.04))
		umbrella.rotation = Vector3(0.06 * (i - 1), i * 1.3, 0.09 * (1 - i))
		_closed(umbrella, COLORS[i])
		_left.append(umbrella)
	_handle = handle("Take an umbrella", Vector3(0.34, 0.66, 0.28), Vector3(0, 0.66, 0), _use)


func _use(player: Player) -> void:
	if Hands.has(self, "umbrella"):
		var back: int = Hands.of(player).item.data.number
		Hands.of(player).discard()
		_left[back].show()
	else:
		for i: int in 3:
			if _left[i].visible:
				_left[i].hide()
				Hands.of(player).take(_carried(i))
				break
	sound("click", Vector3(0, 0.5, 0), -14.0, 0.6)


func _process(_delta: float) -> void:
	var holding := Hands.has(self, "umbrella")
	_handle.prompt = "Put back the umbrella" if holding else "Take an umbrella"
	_handle.enabled = holding or _left.any(func(one: Node3D) -> bool: return one.visible)


func _carried(number: int) -> Held:
	var item := Held.new(&"umbrella", "Umbrella", Vector3(0.1, 0.1, 0.8))
	item.data["number"] = number
	item.verb = "Open"
	var shut := pivot(Vector3.ZERO, item)
	_closed(shut, COLORS[number])
	var open := pivot(Vector3.ZERO, item)
	_opened(open, COLORS[number])
	open.hide()
	var low := Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis(Vector3.BACK, 0.15), Vector3(0.3, -0.75, -0.55))
	var high := Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0.18, -0.5, -0.38))
	item.pose = low
	item.on_use = func(player: Player) -> void:
		var up := not open.visible
		open.visible = up
		shut.visible = not up
		item.pose = high if up else low
		item.transform = item.pose
		item.verb = "Close" if up else "Open"
		Hands.of(player).describe()
		Sounds.play(player.camera, "penthouse_umbrella", Vector3(0, 0, -0.3), -8.0, 1.0 if up else 0.8)
	return item


func _shaft(root: Node3D) -> void:
	tube([Vector3(0, 0, 0), Vector3(0, 0.86, 0)], 0.006, "pent_walnut", root)
	tube([Vector3(0, 0.0, 0), Vector3(0, -0.02, 0)], 0.004, "pent_brass", root)


func _closed(root: Node3D, cloth: String) -> void:
	# Point down in the stand, with the crook at the top.
	_shaft(root)
	lathe([Vector2(0.006, 0.05), Vector2(0.018, 0.12), Vector2(0.03, 0.5), Vector2(0.016, 0.6), Vector2(0.006, 0.61)], Vector3.ZERO, cloth, root)
	cylinder(0.022, 0.012, Vector3(0, 0.54, 0), "pent_brass", root)
	var crook: Array[Vector3] = [Vector3(0, 0.84, 0)]
	for i: int in 9:
		crook.append(Vector3(0.045 - cos(PI * i / 8.0) * 0.045, 0.86 + sin(PI * i / 8.0) * 0.05, 0))
	crook.append(Vector3(0.09, 0.83, 0))
	tube(crook, 0.011, "pent_walnut", root)


func _opened(root: Node3D, cloth: String) -> void:
	tube([Vector3(0, 0, 0), Vector3(0, 0.95, 0)], 0.006, "pent_walnut", root)
	tube([Vector3(0, -0.02, 0), Vector3(0, 0.1, 0)], 0.013, "pent_walnut", root)
	var canopy := PackedVector2Array()
	for i: int in 9:
		var angle := PI / 2.0 * i / 8.0
		canopy.append(Vector2(cos(angle) * 0.56, 0.68 + sin(angle) * 0.24))
	var material := (Blocks.material(cloth) as StandardMaterial3D).duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(Shapes.lathe(canopy, material, 8), Vector3.ZERO, root)
	for i: int in 8:
		var way := Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0))
		tube([Vector3(0, 0.62, 0), way * 0.33 + Vector3.UP * 0.86], 0.002, "pent_brass", root)
