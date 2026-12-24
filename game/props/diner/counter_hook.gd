extends Prop
## A coat hook on the end of a bench. What hangs there can be taken, and anything
## taken from one hook can hang on another.

const NAMES: Dictionary[String, String] = {"hat": "Hat", "jacket": "Letter jacket", "scarf": "Head scarf"}
const POCKETS: Dictionary[String, String] = {
	"hat": "Inside the band: M. TARRANT, and a pencil sketch of a star.", "jacket": "In the pocket: a tire gauge and half a ticket.", "scarf": "It smells of cold air and roses.",
}

@export var holds := ""

var _shown: Node3D
var _use: Interactable


func _ready() -> void:
	remember()
	part(DinerCounterMesh.once("coat hook", func(mesh: DinerCounterMesh) -> void:
		for side: float in [-1.0, 1.0]:
			mesh.tube([Vector3(0, 0.0, 0), Vector3(side * 0.02, -0.012, 0.012), Vector3(side * 0.045, -0.008, 0.028), Vector3(side * 0.055, 0.018, 0.034)], 0.0045, "chrome", 7)
			mesh.ball(Vector3.ONE * 0.014, Vector3(side * 0.055, 0.021, 0.034), "#c4202b r0.3", Vector3.ZERO, 10)
		mesh.cylinder(0.018, 0.02, Vector3(0, 0, 0), "chrome", Vector3.ZERO, 16)), Vector3.ZERO)
	_shown = pivot(Vector3(0.05, 0.02, 0.034))
	_use = handle("", Vector3(0.2, 0.3, 0.16), Vector3(0, -0.08, 0.06), _swap)
	DinerHopNear.watch(self, 2.5, _describe)
	_show()


func capture() -> String:
	return holds


func restore(state: Variant) -> void:
	holds = String(state)
	_show()


func _describe(player: Player) -> void:
	var held := Hands.of(player).item
	if held != null and String(held.id).begins_with("diner_coat:"):
		DinerHopStand.enable(_use, "Hang it up" if holds.is_empty() else "Swap them")
	else:
		DinerHopStand.enable(_use, "" if holds.is_empty() else "Take the " + NAMES[holds].to_lower())


func _swap(player: Player) -> void:
	var mine := holds
	var held := Hands.of(player).item
	holds = ""
	if held != null and String(held.id).begins_with("diner_coat:"):
		holds = String(held.id).get_slice(":", 1)
		Hands.of(player).discard()
	if not mine.is_empty():
		Hands.of(player).take(_coat(mine))
	sound("diner_counter_cloth", Vector3.ZERO, -10.0)
	_show()
	_describe(player)


func _show() -> void:
	for child: Node in _shown.get_children():
		child.queue_free()
	if not holds.is_empty():
		var look := part(_mesh(holds), Vector3(0, 0.0, 0.0), _shown)
		look.rotation.x = 1.4 if holds == "hat" else 0.0
	_use.position.y = -0.2 if holds == "jacket" else -0.05


static func _coat(which: String) -> Held:
	var held := DinerCounterMesh.item(StringName("diner_coat:" + which), NAMES[which], Vector3(0.3, 0.12, 0.3), _mesh(which))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.25, 0.4, 0)), Vector3(0.1, -0.12 if which != "hat" else -0.3, -0.55))
	held.verb = "Check the lining" if which == "hat" else "Check the pockets" if which == "jacket" else "Smell it"
	held.on_use = func(player: Player) -> void: Captions.say(player, POCKETS[which])
	return held


static func _mesh(which: String) -> Mesh:
	return DinerCounterMesh.once("coat " + which, _hat if which == "hat" else _jacket if which == "jacket" else _scarf)


## A gray fedora, its brim down in front.
static func _hat(mesh: DinerCounterMesh) -> void:
	mesh.skin(28, 14, func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var outline: Vector2 = [Vector2(0.155, 0.006), Vector2(0.15, 0.008), Vector2(0.125, 0.004), Vector2(0.095, 0.0), Vector2(0.092, 0.012), Vector2(0.09, 0.035), Vector2(0.086, 0.065), Vector2(0.08, 0.095), Vector2(0.072, 0.115), Vector2(0.06, 0.124), Vector2(0.048, 0.122), Vector2(0.034, 0.113), Vector2(0.022, 0.106), Vector2(0.01, 0.103), Vector2(0, 0.102)][roundi(v * 14)]
		var brim := maxf(outline.x - 0.095, 0.0) / 0.06
		var pinch := 1.0 - 0.16 * clampf((outline.y - 0.05) / 0.07, 0.0, 1.0) * maxf(cos(angle), 0.0)
		return Vector3(sin(angle) * outline.x * 0.88 * pinch, outline.y - brim * 0.022 * maxf(cos(angle), 0.0) + brim * 0.014 * absf(sin(angle)), cos(angle) * outline.x),
		func(_u: float, v: float) -> Color: return Color("2b2724") if v > 0.28 and v < 0.38 else Color("8d8a80"), "r0.95")


static func _jacket(mesh: DinerCounterMesh) -> void:
	mesh.skin(24, 10, func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var fold := 1.0 + 0.13 * sin(angle * 5.0 + v * 2.0) * v
		var wide := lerpf(0.02, 0.17, pow(minf(v * 6.0, 1.0), 0.55)) * fold
		return Vector3(sin(angle) * wide, 0.03 - v * 0.62, 0.05 + cos(angle) * wide * 0.36),
		func(_u: float, v: float) -> Color: return Color("f1e7d0") if v > 0.93 or v < 0.06 else Color("8e1a26"), "r0.9", Transform3D.IDENTITY, true)
	for side: float in [-1.0, 1.0]:
		mesh.tube([Vector3(side * 0.09, -0.045, 0.05), Vector3(side * 0.165, -0.1, 0.06), Vector3(side * 0.187, -0.2, 0.072), Vector3(side * 0.185, -0.32, 0.08), Vector3(side * 0.175, -0.5, 0.08)], 0.043, "#f1e7d0 r0.75", 10)
		mesh.cylinder(0.044, 0.04, Vector3(side * 0.174, -0.51, 0.08), "#8e1a26 r0.9", Vector3.ZERO, 12)
	mesh.text("C", 0.11, Vector3(0.075, -0.2, 0.118), "#f1e7d0 r0.9", "bold", Vector3(-4, 14, 0))


static func _scarf(mesh: DinerCounterMesh) -> void:
	mesh.skin(16, 10, func(u: float, v: float) -> Vector3:
		var angle := u * TAU
		var wide := lerpf(0.012, 0.075, pow(v, 0.7)) * (1.0 + 0.3 * sin(angle * 4.0) * v)
		return Vector3(sin(angle) * wide, 0.01 - v * 0.34 - 0.03 * sin(angle) * v, 0.03 + cos(angle) * wide * 0.4),
		func(u: float, v: float) -> Color: return Color("f4f1e8") if sin(v * 31.0) > 0.75 else Color("2f7fa8"), "r0.6", Transform3D.IDENTITY, true)
