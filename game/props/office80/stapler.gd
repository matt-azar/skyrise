extends Office80PaperProp
## A desk stapler. Slide one sheet under it, add another, and it joins them into
## one document. The origin is where it rests on the desk.

const JAW := Vector3(0, 0.012, 0.09)
const MOST_PAGES := 12

var under: Dictionary = {}

var _arm: Node3D
var _paper: Node3D


func _ready() -> void:
	_arm = pivot(Vector3(0, 0.036, -0.072))
	_arm.rotation.x = -0.13
	var top := Shapes.prism(PackedVector2Array([Vector2(-0.172, -0.003), Vector2(-0.172, 0.006), Vector2(-0.16, 0.013), Vector2(-0.1, 0.019),
			Vector2(-0.03, 0.02), Vector2(0.004, 0.016), Vector2(0.015, 0.006), Vector2(0.015, -0.006), Vector2(-0.03, -0.004)]), 0.03, Blocks.material("#a8342a r0.35"))
	part(top, Vector3.ZERO, _arm).rotation.y = PI / 2.0
	box(Vector3(0.017, 0.009, 0.158), Vector3(0, -0.006, 0.084), "chrome", _arm)
	box(Vector3(0.02, 0.0012, 0.05), Vector3(0, 0.0192, 0.075), "#2a2522 r0.35", _arm).rotation.x = 0.06
	var badge := words("Corvane", 0.0065, Vector3(0, 0.0202, 0.075), Color("e9dfc6"), "round", _arm)
	badge.basis = Basis(Vector3.RIGHT, 0.06) * Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0)
	_paper = pivot(JAW + Vector3(0.088, 0.003, 0.1))
	_paper.rotation.y = 0.12
	live_handle(_prompt, Vector3(0.07, 0.08, 0.22), Vector3(0, 0.04, 0), _use)
	live_handle(func() -> String: return "" if under.is_empty() or has_sheet() else "Take the " + String(under.name),
			Vector3(0.2, 0.03, 0.22), JAW + Vector3(0.09, 0.01, 0.13), func(player: Player) -> void:
				give_to(player, under)
				under = {}
				_show())
	remember()


func capture() -> Dictionary:
	return {"under": under}


func restore(state: Dictionary) -> void:
	under = state.under
	_show()


func _prompt() -> String:
	if has_sheet():
		return "Slide the sheet under" if under.is_empty() else "Staple them together"
	return "Staple"


func _use(player: Player) -> void:
	if has_sheet():
		if under.is_empty():
			under = take_from(player)
			sound("page", JAW, -10.0)
			_show()
			return
		var joined := join(under, carried_sheet())
		if joined.is_empty():
			sound("office80_staple", JAW, -10.0, 0.7)
			Captions.say(self, "Too thick to staple.")
			return
		take_from(player)
		under = joined
		_show()
	_press()


## Both sheets as one document, or nothing if that is too many pages.
static func join(first: Dictionary, second: Dictionary) -> Dictionary:
	var both := first.duplicate(true)
	# Typed marks and copier pictures belong to one page, so what is left is the words.
	for only: String in ["strikes", "picture", "line", "column"]:
		both.erase(only)
	both["pages"] = (first.pages as Array).duplicate(true) + (second.pages as Array).duplicate(true)
	if (both.pages as Array).size() > MOST_PAGES:
		return {}
	both["name"] = "stapled papers"
	return both


func _press() -> void:
	sound("office80_staple", JAW, -5.0, randf_range(0.96, 1.05))
	var tween := create_tween()
	tween.tween_property(_arm, "rotation:x", 0.045, 0.05)
	tween.tween_property(_arm, "rotation:x", -0.13, 0.14).set_delay(0.05)
	if under.is_empty(): # A bent staple drops out.
		var staple := box(Vector3(0.011, 0.0008, 0.002), JAW + Vector3(randf_range(-0.03, 0.03), -0.011, randf_range(0.02, 0.05)), "chrome")
		staple.rotation.y = randf() * PI
		get_tree().create_timer(40.0, false).timeout.connect(staple.queue_free)


func _show() -> void:
	for old: Node in _paper.get_children():
		_paper.remove_child(old)
		old.queue_free()
	if not under.is_empty():
		Office80Sheets.lying(under, _paper)
	refresh()
