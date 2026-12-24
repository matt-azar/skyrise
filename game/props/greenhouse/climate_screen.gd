extends ScreenStation
## The screen of the climate desk. `climate_panel.gd` draws what is on it.

const PANEL := preload("res://game/props/greenhouse/climate_panel.gd")

var panel: PANEL


func _init() -> void:
	super()
	prompt = "Use the climate desk"
	hint = "[1] to [6]  Pages     [Up] [Down] [Enter]  Choose"
	screen_size = Vector2(0.68, 0.51)
	pixels = Vector2i(1024, 768)
	view_distance = 0.8
	field_of_view = 50.0


func _make_interface() -> Control:
	panel = PANEL.new()
	panel.size = pixels
	panel.climate = GreenhouseClimate.of(self)
	return panel


func _ready() -> void:
	super()
	panel.climate.sampled.connect(_refresh)
	panel.clicked.connect(func() -> void: Sounds.play(self, "click", Vector3.ZERO, -14.0))
	panel.climate.garden.changed.connect(func(key: StringName) -> void:
		if key == &"night":
			# The veil darkens everything, so the screen makes up for it.
			var glow := (get_node(^"Glass") as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
			var wanted := Color.WHITE * (1.5 if panel.climate.is_on(key) else 0.8)
			create_tween().tween_property(glow, ^"albedo_color", Color(wanted, 1.0), 2.5))
	((get_node(^"Glass") as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = Color(0.8, 0.8, 0.8)


func _begin() -> void:
	super()
	panel.grab_focus()


func _refresh() -> void:
	panel.queue_redraw()
	if player == null:
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
