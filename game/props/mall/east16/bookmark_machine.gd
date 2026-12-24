extends Prop
## Pull the lever and it prints a bookmark. Each has a line on it.

const LINES: Array[String] = ["You were here.", "Start again from\nthe good part.", "Skip the next page.\nTrust me.", "He did it.", "It gets better\nafter the fire.", "This is not\nyour book.", "Someone else\nis ahead of you.", "Reading alone\nis still reading.", "You have read\nthis line before.", "Half way is\na place too.", "Turn around.\nOnly joking.", "Do not lend."]
const COLORS: Array[String] = ["#d86c9c", "#1f8a86", "#f0b040", "#eaa888", "#6a3a62"]

var printed := 0

var _lever: Node3D
var _slip: Node3D
var _take: Interactable
var _busy := false


func _ready() -> void:
	remember()
	_lever = pivot(Vector3(0.27, 1.05, 0.02))
	tube([Vector3.ZERO, Vector3(0.05, 0.02, 0.06), Vector3(0.06, 0.24, 0.1)], 0.012, "chrome", _lever)
	ball(0.032, Vector3(0.06, 0.27, 0.105), "#d0302c r0.2", _lever)
	_slip = pivot(Vector3(0, 0.93, 0.14))
	handle("Pull the lever", Vector3(0.18, 0.4, 0.24), Vector3(0.32, 1.2, 0.08), _pull)
	_take = handle("Take the bookmark", Vector3(0.14, 0.24, 0.12), Vector3(0, 0.88, 0.2), _taken)
	_take.enabled = false
	_take.collision_layer = 0


func capture() -> int:
	return printed


func restore(state: Variant) -> void:
	printed = int(state)


func _pull(_player: Player) -> void:
	if _busy or _take.enabled:
		return
	_busy = true
	sound("mall_stamp", Vector3(0, 1, 0), -4.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_lever, "rotation:x", 1.1, 0.25)
	tween.tween_property(_lever, "rotation:x", 0.0, 0.5)
	await tween.finished
	_print_slip(_slip)
	_slip.position.y = 1.0
	create_tween().tween_property(_slip, "position:y", 0.86, 0.6)
	_take.enabled = true
	_take.collision_layer = Interactable.LAYER
	_busy = false


func _print_slip(parent: Node3D) -> void:
	for old: Node in parent.get_children():
		old.queue_free()
	box(Vector3(0.055, 0.17, 0.0015), Vector3.ZERO, COLORS[printed % COLORS.size()] + " r0.8", parent)
	words(LINES[printed % LINES.size()], 0.0085, Vector3(0, 0.01, 0.0014), Color("fdf6e6"), "serif_bold", parent)
	words("MARGINALIA", 0.006, Vector3(0, -0.07, 0.0014), Color("fdf6e6"), "deco", parent)


func _taken(player: Player) -> void:
	if not _take.enabled:
		return
	_take.enabled = false
	_take.collision_layer = 0
	var line := LINES[printed % LINES.size()].replace("\n", " ")
	var held := Held.new(&"bookmark", "Bookmark", Vector3(0.06, 0.01, 0.17))
	var face := Node3D.new()
	face.rotation.x = -PI / 2
	face.position.y = 0.003
	held.add_child(face)
	_print_slip(face)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(0.14, -0.14, -0.38))
	held.verb = "Read"
	held.on_use = func(by: Player) -> void: Captions.say(by, "\"%s\"" % line)
	for old: Node in _slip.get_children():
		old.queue_free()
	printed += 1
	Hands.of(player).take(held)
