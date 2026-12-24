extends Prop
## A crown of kelp on its cushion. It can be tried on.

const MODEL := "res://art/models/cathedral_crypt/kelp_crown.glb"
const REST := Vector3(0, 0.075, 0)
const CARRIED := Vector3(0.2, -0.27, -0.5)

var _crown: Held
var _handle: Interactable
var _worn := false


func _ready() -> void:
	_crown = Held.new(&"cathedral_crypt_crown", "Crown of kelp", Vector3(0.22, 0.12, 0.22))
	var shape := (load(MODEL) as PackedScene).instantiate() as Node3D
	_crown.add_child(shape)
	Blocks.light_from_probes(_crown)
	_crown.verb = "Put it on"
	_crown.on_use = _wear
	_crown.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0, 0)), CARRIED)
	_crown.position = REST
	add_child(_crown)
	_handle = handle("Lift the crown", Vector3(0.26, 0.16, 0.26), REST + Vector3(0, 0.06, 0), _use)


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	sound("cathedral_crypt_sprig", REST, -4.0, 0.7)
	if hands.item == _crown:
		_set_worn(false)
		hands.give()
		_crown.transform = Transform3D(Basis.IDENTITY, REST)
		add_child(_crown)
		_handle.prompt = "Lift the crown"
		return
	var lying := _crown.get_parent()
	if lying is Hands.Dropped:
		lying.remove_child(_crown)
		lying.queue_free()
	_set_worn(false)
	hands.take(_crown)
	_handle.prompt = "Put the crown back"
	Captions.say(self, "It weighs nothing, and smells of low tide.")


func _wear(player: Player) -> void:
	_set_worn(not _worn)
	_crown.transform = _crown.pose
	Hands.of(player).describe()
	Sounds.play(player, "cathedral_crypt_sprig", Vector3(0, 1.7, 0), -6.0, 0.7)
	if _worn:
		Captions.say(self, "It fits. It would fit anyone.")


func _set_worn(now: bool) -> void:
	_worn = now
	_crown.verb = "Take it off" if now else "Put it on"
	# Upside down, so its fronds hang where the wearer sees them.
	_crown.pose = Transform3D(Basis.from_euler(Vector3(PI, 0.4, 0)), Vector3(0, 0.118, -0.03)) if now else Transform3D(Basis.from_euler(Vector3(0.35, 0, 0)), CARRIED)
