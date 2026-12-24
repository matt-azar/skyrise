extends Prop
## A copier that copies. Put any sheet of paper on the glass. With nothing on the
## glass it still copies something.

const SECONDS := 2.9

var copies := 0

var _lid: Node3D
var _bar: MeshInstance3D
var _glow: OmniLight3D
var _button: Interactable
var _tray: Node3D
var _count: Label3D
var _on_glass: Node3D
var _page: Dictionary = {}
var _busy := false


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.985, -0.26))
	rounded(Vector3(0.62, 0.035, 0.5), 0.012, Vector3(0, 0.018, 0.25), "#d9cfb8 r0.5", _lid)
	rounded(Vector3(0.2, 0.015, 0.02), 0.006, Vector3(0, 0.02, 0.505), "#14213d r0.4", _lid)
	_bar = box(Vector3(0.02, 0.004, 0.4), Vector3(-0.26, 0.975, 0), "#d8ffe8 g4")
	_bar.hide()
	_glow = lamp(Vector3(0, 1.05, 0.2), Color("c8ffe0"), 0.0, 1.6)
	_count = words("", 0.03, Vector3(0.17, 0.914, 0.3), Color("4cff7a"), "terminal")
	_tray = pivot(Vector3(-0.5, 0.62, 0))
	_button = handle("Make a copy", Vector3(0.7, 0.5, 0.66), Vector3(0, 0.98, 0), func(player: Player) -> void: _start(player))
	_show()


func capture() -> Variant:
	return copies


func restore(state: Variant) -> void:
	copies = int(state)
	_show()


## True once a copy lies in the tray.
func has_copy() -> bool:
	return _tray.get_child_count() > 0


func _start(player: Player) -> void:
	if _busy:
		return
	var hands := Hands.of(player)
	var original: Held = null
	if hands.item != null and hands.item.data.has("page"):
		original = hands.give()
		_page = (original.data.page as Dictionary).duplicate(true)
		original.queue_free()
		_on_glass = pivot(Vector3(0, 0.978, 0))
		box(Vector3(0.21, 0.002, 0.28), Vector3.ZERO, "#efe8d6 r0.9", _on_glass)
	_busy = true
	_button.enabled = false
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	if original != null:
		_lid.rotation.x = -1.2
		tween.tween_property(_lid, "rotation:x", 0.0, 0.4)
	else:
		tween.tween_interval(0.1)
	sound("tv_copier", Vector3(0, 0.7, 0), -7.0)
	_bar.show()
	_bar.position.x = -0.26
	tween.tween_property(_glow, "light_energy", 1.6, 0.2)
	tween.tween_property(_bar, "position:x", 0.26, SECONDS * 0.6)
	tween.tween_property(_glow, "light_energy", 0.0, 0.2)
	await get_tree().create_timer(SECONDS, false).timeout
	_bar.hide()
	_busy = false
	_button.enabled = true
	copies += 1
	_show()
	var had := not _page.is_empty()
	var page := _page if had else {"lines": [], "size": [0.21, 0.28], "headline": "Lit window"}
	page["style"] = "copy" if had else "window"
	_put_in_tray(page)
	if had and is_instance_valid(player): # And the original back again.
		var back := page.duplicate(true)
		back["style"] = "wire" if String(back.get("paper", "")) == "#ece6d2" else ""
		_on_glass.queue_free()
		Hands.of(player).take(NewsSheet.held(back, "Original"))
	elif not had:
		Captions.say(self, "There was nothing on the glass.", 4.0)
	_page = {}
	fact("tv_photocopier")


func _put_in_tray(page: Dictionary) -> void:
	for old: Node in _tray.get_children():
		_tray.remove_child(old)
		old.queue_free()
	var held := NewsSheet.held(page, "Photocopy")
	_tray.add_child(held)
	held.position = Vector3.ZERO
	held.rotation = Vector3(0, PI / 2.0, 0.1)
	var pick := handle("Take the copy", Vector3(0.34, 0.12, 0.3), Vector3(0, 0.04, 0), func(player: Player) -> void:
		_tray.remove_child(held)
		held.rotation = Vector3.ZERO
		Hands.of(player).take(held)
		for left: Node in _tray.get_children():
			left.queue_free(), _tray)
	pick.name = "Pick"


func _show() -> void:
	_count.text = "%03d" % (copies + 559)
