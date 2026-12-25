class_name CathedralRoofTea
extends Prop
## A spirit stove with a kettle, and mugs. Light the stove, wait for the whistle, pour a mug, drink it.
## The top of whatever it stands on is at `high`.

@export var high := 0.74

const BOILS := 14.0 ## Seconds

var lit := false
var heat := 0.0

var _flame: Node3D
var _steam: Node3D
var _whistle: AudioStreamPlayer3D
var _kettle: Interactable
var _mugs: Array[Node3D] = []
var _boiled := false


func _ready() -> void:
	var made := BowlingAssembly.new()
	var stove := Vector3(-0.16, high, 0)
	made.lathe([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.075, 0.04), Vector2(0.03, 0.05), Vector2(0.02, 0.07), Vector2(0, 0.07)], stove, CathedralRoof.BRASS)
	for i: int in 3:
		var a := TAU * i / 3.0
		made.tube([stove + Vector3(sin(a) * 0.095, 0, cos(a) * 0.095), stove + Vector3(sin(a) * 0.085, 0.13, cos(a) * 0.085), stove + Vector3(sin(a) * 0.03, 0.135, cos(a) * 0.03)], 0.005, CathedralRoof.IRON, 6)
	var pot := stove + Vector3(0, 0.138, 0)
	made.lathe([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.1, 0.02), Vector2(0.095, 0.09), Vector2(0.05, 0.14), Vector2(0.045, 0.142), Vector2(0.01, 0.155), Vector2(0.012, 0.175), Vector2(0, 0.18)], pot, "#1f3f94 r0.35")
	made.tube([pot + Vector3(0.085, 0.05, 0), pot + Vector3(0.13, 0.07, 0), pot + Vector3(0.15, 0.13, 0)], 0.013, "#1f3f94 r0.35")
	made.tube([pot + Vector3(-0.07, 0.11, 0), pot + Vector3(-0.06, 0.21, 0), pot + Vector3(0.0, 0.235, 0), pot + Vector3(0.06, 0.21, 0), pot + Vector3(0.05, 0.12, 0)], 0.007, CathedralRoof.IRON)
	part(made.build(), Vector3.ZERO)
	_flame = MobyCraft.flame(self, stove + Vector3(0, 0.068, 0), 1.1)
	_steam = MobyCraft.steam(self, pot + Vector3(0.16, 0.13, 0), 0.12, 0.34)
	_whistle = loop("loop_cathedral_roof_kettle", pot, -14.0, 14.0)
	handle("Light the stove", Vector3(0.22, 0.12, 0.22), stove + Vector3(0, 0.06, 0.02), func(_player: Player) -> void: _light(not lit)).name = "Stove"
	_kettle = handle("Pour a mug of tea", Vector3(0.24, 0.24, 0.2), pot + Vector3(0, 0.12, 0), _pour)
	for i: int in 2:
		var mug := part(MobyCraft.mug_mesh(), Vector3(0.14 + 0.12 * i, high, 0.03 - 0.07 * i))
		mug.rotation.y = 0.8 + i
		_mugs.append(mug)
	_light(false)


func _light(now: bool) -> void:
	lit = now
	_flame.visible = lit
	(get_node(^"Stove") as Interactable).prompt = "Put out the stove" if lit else "Light the stove"
	sound("cathedral_roof_match" if lit else "cathedral_roof_puff", Vector3(-0.16, high, 0), -9.0)
	if not lit:
		heat = 0.0
		_boil(false)
	set_process(lit)


func _process(delta: float) -> void:
	heat += delta
	if heat > BOILS and not _boiled:
		_boil(true)
	if heat > 90.0 or not CathedralRoof.near(self, 25.0): # Somebody has to be here to mind it.
		_light(false)


func _boil(now: bool) -> void:
	_boiled = now
	_steam.visible = now
	if now:
		_whistle.play()
	else:
		_whistle.stop()


func _pour(player: Player) -> void:
	if not _boiled:
		Captions.say(self, "The water has not boiled yet." if lit else "The kettle is cold. Light the stove first.", 2.0)
		return
	sound("cathedral_roof_pour", Vector3(0, high, 0), -8.0)
	_light(false)
	var mug := CathedralRoof.held(&"cathedral_tea", "Mug of tea", MobyCraft.mug_mesh(), Transform3D(Basis.IDENTITY, Vector3(0.2, -0.27, -0.45)))
	var tea := MeshInstance3D.new()
	tea.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.034, 0), Vector2(0, 0.001)]), Blocks.material("#6b3a1a r0.15"), 16)
	tea.position.y = 0.075
	mug.add_child(tea)
	MobyCraft.eaten(mug, "Drink", 4, "cathedral_roof_sip", func(left: int) -> void:
		tea.position.y = 0.012 + 0.016 * left
		tea.visible = left > 0, "The mug is empty.")
	Hands.of(player).take(mug)
