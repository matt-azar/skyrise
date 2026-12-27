extends Prop
## An iron safe with the vessels of the altar: chalices, a ciborium for the bread, and patens. They are
## scans of real ones. Its key hangs on the board.

const VESSELS: Array[Array] = [ # The scan, and where it stands
	["cathedral_treasury_chalice_gilt", Vector3(-0.20, 0.52, 0.02)], ["cathedral_treasury_chalice_wawel", Vector3(0.0, 0.52, 0.04)], ["cathedral_treasury_chalice_basket", Vector3(0.20, 0.52, 0.0)],
	["cathedral_treasury_pyx", Vector3(-0.17, 0.16, 0.02)], ["cathedral_treasury_paten", Vector3(0.07, 0.165, 0.10)], ["cathedral_treasury_paten", Vector3(0.23, 0.165, 0.04)],
]

var unlocked := false
var is_open := false
var polished := 0

var _hinge: Node3D
var _wheel: Node3D
var _door: Interactable
var _vessels: Array[MeshInstance3D] = []
var _polish: Interactable


func _ready() -> void:
	remember()
	const GREEN := "#23332c r0.5 m0.3"
	_hinge = pivot(Vector3(-0.36, 0.14, 0.29))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.71, 1.05, 0.06), 0.012, Vector3(0.355, 0.525, 0), GREEN)
	made.box(Vector3(0.6, 0.94, 0.03), Vector3(0.355, 0.525, -0.04), "#6d747a r0.35 m0.8")
	for y: float in [0.13, 0.92]:
		made.cylinder(0.018, 0.12, Vector3(-0.004, y, 0.022), CathedralCloister.BRASS)
	made.box(Vector3(0.5, 0.004, 0.003), Vector3(0.355, 0.9, 0.0315), "#b08a3c r0.4 m0.7")
	made.box(Vector3(0.5, 0.004, 0.003), Vector3(0.355, 0.15, 0.0315), "#b08a3c r0.4 m0.7")
	made.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.026, 0.008), Vector2(0, 0.008)], Vector3(0.22, 0.58, 0.03), CathedralCloister.BRASS, Vector3(90, 0, 0))
	made.box(Vector3(0.006, 0.02, 0.004), Vector3(0.22, 0.575, 0.0385), "#0b0908 r1")
	part(made.build(), Vector3.ZERO, _hinge)
	_wheel = pivot(Vector3(0.5, 0.58, 0.07), _hinge)
	var spokes := BowlingAssembly.new()
	for i: int in 3:
		var a := i * TAU / 3.0
		spokes.tube([Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 0.085], 0.009, CathedralCloister.BRASS)
		spokes.ball(Vector3.ONE * 0.03, Vector3(cos(a), sin(a), 0) * 0.09, CathedralCloister.BRASS)
	spokes.cylinder(0.022, 0.06, Vector3(0, 0, -0.015), CathedralCloister.BRASS, Vector3(90, 0, 0))
	part(spokes.build(), Vector3.ZERO, _wheel)
	_door = handle("", Vector3(0.72, 1.05, 0.1), Vector3(0.355, 0.525, 0.02), _used, _hinge)
	for row: Array in VESSELS:
		_vessels.append(part(CathedralCloister.scan(String(row[0])), row[1]))
	_polish = handle("Polish the silver", Vector3(0.68, 0.6, 0.3), Vector3(0, 0.45, 0.06), _rub)
	_show(true)


func _used(_player: Player) -> void:
	if not unlocked:
		if Hands.has(self, "cathedral_key:safe"):
			unlocked = true
			sound("hotel_key", Vector3(0, 0.7, 0.3), -6.0, 0.7)
			Captions.say(self, "The key turns.")
			_ask()
		elif Hands.has(self, "cathedral_key"):
			sound("office80_safe_locked", Vector3(0, 0.7, 0.3), -8.0)
			Captions.say(self, "This is not the right key.")
		else:
			sound("office80_safe_locked", Vector3(0, 0.7, 0.3), -8.0)
			Captions.say(self, "The safe is locked. The keys hang on the board across the room.")
		return
	is_open = not is_open
	sound("bowling_safe_open" if is_open else "hotel_safe_door", Vector3(0, 0.7, 0.3), -6.0)
	_show(false)


func _rub(_player: Player) -> void:
	if polished >= 3:
		Captions.say(self, "The silver is clean.")
		return
	polished += 1
	sound("bowling_bar_cloth", Vector3(0, 0.5, 0.1), -6.0)
	Captions.say(self, ["The silver is still dull.", "It is getting brighter.", "The silver is clean."][polished - 1])
	_shine()


## Tarnish lies over the metal until it is rubbed off.
func _shine() -> void:
	var dull := 1.0 - polished / 3.0
	for vessel: MeshInstance3D in _vessels:
		var tarnish: StandardMaterial3D = null
		if dull > 0.0:
			tarnish = StandardMaterial3D.new()
			tarnish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tarnish.albedo_color = Color(0.09, 0.075, 0.06, 0.62 * dull)
			tarnish.roughness = 0.7
		vessel.material_overlay = tarnish


func _ask() -> void:
	_door.prompt = "Close the safe" if is_open else "Open the safe" if unlocked else "Try the safe"
	CathedralCloister.allow(_polish, is_open)


func _show(at_once: bool) -> void:
	_ask()
	_shine()
	var to := deg_to_rad(-112.0) if is_open else 0.0
	if at_once:
		_hinge.rotation.y = to
		return
	var way := create_tween()
	if is_open:
		way.tween_property(_wheel, ^"rotation:z", _wheel.rotation.z - TAU * 0.6, 0.5)
	way.tween_property(_hinge, ^"rotation:y", to, 1.0).set_trans(Tween.TRANS_SINE)
	if not is_open:
		way.tween_property(_wheel, ^"rotation:z", _wheel.rotation.z + TAU * 0.6, 0.5)


func capture() -> Dictionary:
	return {"unlocked": unlocked, "open": is_open, "polished": polished}


func restore(state: Dictionary) -> void:
	unlocked = bool(state.get("unlocked", false))
	is_open = bool(state.get("open", false))
	polished = int(state.get("polished", 0))
	_show(true)
