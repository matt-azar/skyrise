extends Prop
## Four knife switches, one for the screens of each tier, and a master.

const LEFT := -0.6
const APART := 0.3
const HINGE := Vector3(0, 1.28, 0.09)

var net: SecurityNet

var _arms: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []


func _ready() -> void:
	net = SecurityNet.of(self)
	for i: int in SecurityNet.TIERS + 1:
		var x := LEFT + i * APART
		var arm := pivot(HINGE + Vector3(x, 0, 0))
		for side: float in [-0.028, 0.028]:
			box(Vector3(0.012, 0.2, 0.006), Vector3(side, 0.1, 0), "hotel_brass", arm)
		rounded(Vector3(0.09, 0.05, 0.04), 0.015, Vector3(0, 0.215, 0), "#161311 r0.35" if i < SecurityNet.TIERS else "#8c2a20 r0.35", arm)
		_arms.append(arm)
		if i < SecurityNet.TIERS:
			_lamps.append(ball(0.016, Vector3(x, 1.62, 0.075), "#3a2f1c r0.4"))
			var lever := handle("", Vector3(0.2, 0.4, 0.2), HINGE + Vector3(x, 0.1, 0.05), _throw.bind(i))
			lever.name = "Tier%d" % (i + 1)
		else:
			var lever := handle("", Vector3(0.2, 0.4, 0.2), HINGE + Vector3(x, 0.1, 0.05), _throw_all)
			lever.name = "Master"
	net.tier_switched.connect(func(_tier: int, _on: bool) -> void: _show())
	FloorManager.when_complete(_show.bind(true))


func _throw(_player: Player, tier: int) -> void:
	sound("security_switch_lever", HINGE, 0.0)
	net.switch_tier(tier, not net.tiers_on[tier])


func _throw_all(_player: Player) -> void:
	sound("security_switch_lever", HINGE, 0.0, 0.85)
	var on := not net.tiers_on.has(true)
	for tier: int in SecurityNet.TIERS:
		net.switch_tier(tier, on)
		await get_tree().create_timer(0.35, false).timeout


func _show(at_once := false) -> void:
	for i: int in _arms.size():
		var on: bool = net.tiers_on[i] if i < SecurityNet.TIERS else net.tiers_on.has(true)
		var turn := 0.12 if on else 1.75
		if at_once:
			_arms[i].rotation.x = turn
		else:
			create_tween().tween_property(_arms[i], "rotation:x", turn, 0.14)
		var lever := get_node("Tier%d" % (i + 1) if i < SecurityNet.TIERS else ^"Master") as Interactable
		lever.prompt = ("Switch off " if on else "Switch on ") + (["the ground tier", "the second tier", "the third tier", "the top tier", "every tier"][i] as String)
		if i < SecurityNet.TIERS:
			_lamps[i].mesh.surface_set_material(0, Blocks.material("#e0a040 r0.3 g2.5" if on else "#3a2f1c r0.4"))
