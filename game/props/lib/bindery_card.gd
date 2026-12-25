class_name LibBinderyCard
extends Held
## A printed card or bookplate, to carry, read and hang on the drying line.

const WIDE := Vector2(0.13, 0.087)

var about: Dictionary = {}

var _view: SubViewport


## `of` has plate, face, ornament, line_1 and line_2.
func _init(of: Dictionary) -> void:
	super(&"bindery_card", "Bookplate" if bool(of.get("plate", false)) else "Printed card", Vector3(WIDE.x, 0.002, WIDE.y))
	about = of
	verb = "Read"
	mass = 0.02
	pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(66), deg_to_rad(-6), 0)), Vector3(0.1, -0.13, -0.34))
	on_use = func(player: Player) -> void: Captions.say(player, words_on(), 3.0)
	_view = LibBinderyPage.picture(about)
	add_child(_view)
	_view.tree_entered.connect(func() -> void: _view.render_target_update_mode = SubViewport.UPDATE_ONCE)
	var face := PlaneMesh.new()
	face.size = WIDE
	face.material = LibBinderyPage.on(_view)
	var sheet := MeshInstance3D.new()
	sheet.mesh = face
	sheet.position.y = 0.0016
	add_child(sheet)
	var back := MeshInstance3D.new()
	back.mesh = Ironwork.box(Vector3(WIDE.x, 0.0014, WIDE.y), 0.0, "#e0d4b4 r0.95")
	back.position.y = 0.0007
	add_child(back)


func words_on() -> String:
	return "%s%s. %s" % ["From the books of " if bool(about.get("plate", false)) else "", String(about.line_1).trim_suffix("."), about.line_2]
