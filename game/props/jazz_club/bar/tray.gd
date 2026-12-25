class_name LullBarTray
extends Held
## A round copper tray with up to three drinks on it. F sips the newest.
##
## Its id is "drink:<recipe>" for the newest drink, or "tray" when it is empty, and data["glass"] is that drink's glass,
## so anything that takes a drink takes this too.

const MOST := 3
const SPOTS: Array[Vector3] = [Vector3(-0.045, 0.012, 0.045), Vector3(0.07, 0.012, 0.0), Vector3(-0.04, 0.012, -0.065)]

## Each has glass, id, name, taste, tastes (see LullBarDrinks.tastes) and sips.
var drinks: Array[Dictionary] = []
var _busy := false


func _init() -> void:
	super(&"tray", "Tray", Vector3(0.3, 0.05, 0.3))
	mass = 0.6
	pose = Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.05, -0.37, -0.56))
	on_use = func(player: Player) -> void: sip(player)
	add_child(make_plate())
	_describe()


static func make_plate() -> Node3D:
	var root := Node3D.new()
	var plate := MeshInstance3D.new()
	plate.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.135, 0), Vector2(0.15, 0.004), Vector2(0.156, 0.017), Vector2(0.153, 0.019), Vector2(0.147, 0.009), Vector2(0.134, 0.0075), Vector2(0, 0.0075)]), Blocks.material("#c77a55 r0.3 m0.9"), 40)
	root.add_child(plate)
	var cork := MeshInstance3D.new()
	cork.mesh = Blocks.cylinder_mesh(Vector3(0.256, 0.003, 0.256), "#17203a r0.95")
	cork.position.y = 0.0095
	root.add_child(cork)
	return root


func put(drink: Dictionary) -> void:
	drinks.append(drink)
	var glass := drink.glass as BarGlass
	if glass.get_parent() != null:
		glass.get_parent().remove_child(glass)
	add_child(glass)
	_describe()


## Takes one drink off, for whoever serves it.
func lift(index: int) -> Dictionary:
	var drink := drinks[index]
	drinks.remove_at(index)
	remove_child(drink.glass as Node)
	_describe()
	return drink


func sip(player: Player) -> void:
	if drinks.is_empty() or _busy:
		return
	var drink: Dictionary = drinks.back()
	var glass := drink.glass as BarGlass
	var left := glass.total()
	if left <= 0.0:
		return
	_busy = true
	glass.sip(maxf(0.7, left * 0.22) if left > 1.0 else left)
	Sounds.play(player.camera, "bowling_bar_sip", Vector3(0, -0.1, -0.3), -10.0, randf_range(0.92, 1.08))
	drink.sips = int(drink.get("sips", 0)) + 1
	if int(drink.sips) == 1:
		Captions.say(self, String(drink.taste))
	var low := glass.position
	var raise := func(part: float) -> void:
		if is_instance_valid(glass) and glass.get_parent() == self:
			glass.position = low + Vector3(-0.05, 0.2, 0.12) * part
			glass.rotation.x = 0.6 * part
			glass.level_off()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(raise, 0.0, 1.0, 0.28)
	tween.tween_interval(0.25)
	tween.tween_method(raise, 1.0, 0.0, 0.4)
	tween.tween_callback(func() -> void: _busy = false)
	_describe()
	Hands.of(player).describe()


func _describe() -> void:
	for i: int in drinks.size():
		(drinks[i].glass as Node3D).position = SPOTS[i]
	data = {"glass": null if drinks.is_empty() else drinks.back().glass}
	if drinks.is_empty():
		id = &"tray"
		title = "Tray"
		verb = ""
		size.y = 0.05
		return
	var newest: Dictionary = drinks.back()
	id = StringName("drink:" + String(newest.id))
	title = String(newest.name) if drinks.size() == 1 else "%s, and %d more" % [newest.name, drinks.size() - 1]
	verb = "Sip" if (newest.glass as BarGlass).total() > 0.0 else ""
	size.y = 0.2
