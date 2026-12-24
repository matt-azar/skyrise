class_name CathedralCryptShrine
extends Prop
## Saint Maren's stone boat, and the lamp over it that is never quite out. It wants its wick
## trimmed, then oil, then a flame. The tools lie on the table by the prow.

const WICK := Vector3(0.86, 1.47, 0) ## tools/floors/cathedral_crypt.py hangs the lamp here.
const LOW := 0.75 # How big the flame is before anyone sees to it.
const BRIGHT := 2.7
const SAUCERS := 11 # Eleven boats came home.

var trimmed := false
var filled := false
var kept := false

var _flame: MultiMeshInstance3D
var _halo: MeshInstance3D
var _light: OmniLight3D
var _oil: MeshInstance3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	var saucers: Array[Vector3] = []
	for i: int in SAUCERS:
		saucers.append(Vector3(-1.1 + 0.44 * (i % 6), 0.178, 0.335 if i < 6 else -0.335))
	CathedralCryptFlames.add(self, saucers, 1.5)
	var here: Array[Vector3] = [Vector3.ZERO]
	_flame = CathedralCryptFlames.add(self, here, 1.0)
	_flame.position = WICK
	_halo = CathedralCryptFlames.halo(self, WICK + Vector3(0, 0.03, 0), 0.5)
	_light = lamp(WICK + Vector3(0, 0.12, 0), Color("ffb56b"), 1.0, 8.0)
	_oil = cylinder(0.078, 0.004, WICK - Vector3(0, 0.05, 0), "#5a3c12 r0.08")
	_handle = handle("See to the lamp", Vector3(0.3, 0.34, 0.3), WICK, _tend)
	handle("Look into the boat", Vector3(0.7, 0.16, 0.6), Vector3(-0.35, 0.99, 0), func(_player: Player) -> void:
		Captions.say(self, "A folded coat and a coil of rope, all in stone. Room for one more."))
	handle("Look at the little lamps", Vector3(2.6, 0.3, 0.9), Vector3(0, 0.27, 0), func(_player: Player) -> void:
		Captions.say(self, "Twelve niches, and eleven lamps. The twelfth is swept clean."))
	_show(true)


func _tend(player: Player) -> void:
	if kept:
		_dip()
		Captions.say(self, "You cup a hand around it. It dips, and comes up again.")
	elif not trimmed:
		if Hands.has(self, "cathedral_crypt_trimmers"):
			trimmed = true
			sound("cathedral_crypt_trim", WICK, -4.0)
			Captions.say(self, "The black end comes away. The flame shrinks to a blue bead.")
			_show()
		else:
			Captions.say(self, "The wick is long and crusted. There are trimmers on the table.")
	elif not filled:
		if Hands.has(self, "cathedral_crypt_oil"):
			filled = true
			sound("cathedral_crypt_oil", WICK, -4.0)
			Captions.say(self, "It takes nearly the whole can.")
			_show()
		else:
			Captions.say(self, "Trimmed, but nearly dry. It wants oil.")
	elif Hands.has(self, "cathedral_crypt_taper"):
		kept = true
		sound("cathedral_crypt_bloom", WICK, -2.0)
		_show()
		Cathedral.keep(self, "lamp")
		var here := Cathedral.of(self)
		if here != null:
			here.tell(&"lamp")
	else:
		Captions.say(self, "Trimmed and full. Now it only wants a flame.")
	player.velocity = Vector3.ZERO


func _show(instant := false) -> void:
	var size := BRIGHT if kept else 0.45 if trimmed else LOW
	_oil.visible = filled
	if instant:
		_flame.scale = Vector3.ONE * size
		_halo.scale = Vector3.ONE * size * 0.32
		_light.light_energy = _energy()
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var seconds := 2.2 if kept else 0.5
	_tween.tween_property(_flame, ^"scale", Vector3.ONE * size, seconds)
	_tween.tween_property(_halo, ^"scale", Vector3.ONE * size * 0.32, seconds)
	_tween.tween_property(_light, ^"light_energy", _energy(), seconds)


func _energy() -> float:
	return 2.0 if kept else 0.45 if trimmed else 0.8


func _dip() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	for low: bool in [true, false]:
		_tween.tween_property(_flame, ^"scale", Vector3.ONE * BRIGHT * (0.35 if low else 1.0), 0.5)
		_tween.parallel().tween_property(_light, ^"light_energy", _energy() * (0.35 if low else 1.0), 0.5)


func capture() -> Dictionary:
	return {"trimmed": trimmed, "filled": filled, "kept": kept}


func restore(state: Dictionary) -> void:
	trimmed = bool(state.get("trimmed", false))
	filled = bool(state.get("filled", false))
	kept = bool(state.get("kept", false))
	_show(true)
