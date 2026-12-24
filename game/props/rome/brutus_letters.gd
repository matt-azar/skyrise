class_name RomeBrutusLetters
extends ScreenStation
## The slope of Brutus' desk, with Cassius' signed letter on the left and one of those
## thrown in at the window on the right.

var sheet: RomeBrutusLettersSheet

const RESTING := Color(0.42, 0.37, 0.31)
const READING := Color(0.98, 0.93, 0.84)


func _init() -> void:
	super()
	screen_size = Vector2(0.96, 0.6)
	pixels = Vector2i(RomeBrutusLettersSheet.DOTS)
	view_distance = 0.72
	prompt = "Compare the letters"


func _ready() -> void:
	super()
	_glass().albedo_color = RESTING
	_glass().texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


func _glass() -> StandardMaterial3D:
	return ((get_node(^"Glass") as MeshInstance3D).mesh as QuadMesh).material as StandardMaterial3D


func _make_interface() -> Control:
	sheet = RomeBrutusLettersSheet.new()
	return sheet


func use(by: Player) -> void:
	var window := get_viewport().get_visible_rect().size
	var half := maxf(screen_size.y, screen_size.x * window.y / maxf(window.x, 1.0)) / 2.0 * 1.05
	field_of_view = rad_to_deg(2.0 * atan(half / view_distance))
	hint = "Mouse  Move the glass      [Click]  Take or compare a letter      [A] [D]  Other papers      [Esc]  Leave"
	super(by)


func _begin() -> void:
	super()
	sheet.in_use = true
	create_tween().tween_property(_glass(), ^"albedo_color", READING, 0.5)


func _finish() -> void:
	sheet.in_use = false
	sheet.queue_redraw()
	super()
	_glass().albedo_color = RESTING


func _station_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		super(event)
	elif event.is_action_pressed(&"left"):
		sheet.turn(-1)
	elif event.is_action_pressed(&"right"):
		sheet.turn(1)
	elif Captions.picked(event) >= 0:
		sheet.hold(Captions.picked(event))
