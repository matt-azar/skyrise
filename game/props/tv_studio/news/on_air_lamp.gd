extends Prop
## The lit box over the way into the studio. It follows whether the station is live.

var _words: Label3D
var _panel: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	_panel = box(Vector3(0.74, 0.2, 0.012), Vector3(0, 0, 0.076), "#5a1a12 r0.4")
	_words = words("ON AIR", 0.17, Vector3(0, 0, 0.084), Color.WHITE, "bold")
	_light = lamp(Vector3(0, -0.15, 0.4), Color("ff5030"), 0.0, 3.2)
	var net := TvNet.of(self)
	net.on_air_changed.connect(_show)
	_show(net.on_air)


func _show(live: bool) -> void:
	_panel.mesh.surface_set_material(0, Blocks.material("#ff3a24 g2" if live else "#4a1812 r0.4"))
	_words.modulate = Color("fff4e0") if live else Color("a8806a")
	_light.light_energy = 1.4 if live else 0.0
