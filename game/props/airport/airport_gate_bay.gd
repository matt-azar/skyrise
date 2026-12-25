class_name AirportGateBay
extends Prop
## A gate whose bridge has been withdrawn: a short box against the windows with a
## door. Behind it is a rail, and fog. The front, with the door, faces +Z.

const WIDE := 2.2
const DEEP := 1.55
const TALL := 2.75

var door: AirportGateDoor

var _wind: AudioStreamPlayer3D


func _ready() -> void:
	var weld := Office80Weld.new()
	for side: float in [-1.0, 1.0]:
		weld.box(Vector3(0.1, TALL, DEEP), Vector3(side * (WIDE / 2.0 - 0.05), TALL / 2.0, 0), "airport_wall")
		weld.box(Vector3((WIDE - 1.05) / 2.0, TALL, 0.1), Vector3(side * (WIDE + 1.05) / 4.0, TALL / 2.0, DEEP / 2.0 - 0.05), "airport_wall")
		Blocks.add_shape(self, "Side", Vector3(0.1, TALL, DEEP), Vector3(side * (WIDE / 2.0 - 0.05), TALL / 2.0, 0))
		Blocks.add_shape(self, "Front", Vector3((WIDE - 1.05) / 2.0, TALL, 0.1), Vector3(side * (WIDE + 1.05) / 4.0, TALL / 2.0, DEEP / 2.0 - 0.05))
	weld.box(Vector3(1.05, TALL - 2.1, 0.1), Vector3(0, (TALL + 2.1) / 2.0, DEEP / 2.0 - 0.05), "airport_wall")
	part(AirportKit.mesh("rooms/doors", "door_frame"), Vector3(0, 0, DEEP / 2.0 - 0.05))
	weld.box(Vector3(WIDE, 0.08, DEEP), Vector3(0, TALL - 0.04, 0), "airport_wall")
	weld.box(Vector3(WIDE - 0.2, 0.012, DEEP - 0.1), Vector3(0, 0.006, -0.02), "airport_bridge_floor")
	weld.box(Vector3(WIDE - 0.2, 0.02, 0.12), Vector3(0, 0.012, -DEEP / 2.0 + 0.14), AirportKit.YELLOW)
	for bar: Array in [[1.02, 0.026, "#b8231c r0.5"], [0.55, 0.02, "#d9d4c4 r0.5"]]:
		weld.tube(PackedVector3Array([Vector3(-WIDE / 2.0 + 0.1, bar[0], -DEEP / 2.0 + 0.3), Vector3(WIDE / 2.0 - 0.1, bar[0], -DEEP / 2.0 + 0.3)]), bar[1], bar[2], 10)
		for side: float in [-1.0, 1.0]:
			weld.cylinder(0.05, 0.012, Vector3(side * (WIDE / 2.0 - 0.106), bar[0], -DEEP / 2.0 + 0.3), AirportKit.STEEL, Vector3(0, 0, 90))
	part(weld.done(), Vector3.ZERO).name = "Box"
	Blocks.add_shape(self, "Rail", Vector3(WIDE, TALL, 0.1), Vector3(0, TALL / 2.0, -DEEP / 2.0 + 0.3))
	words("NO BRIDGE", 0.085, Vector3(0, 0.785, -DEEP / 2.0 + 0.3), Color("d9d4c4"), "sign")
	var fog := part(QuadMesh.new(), Vector3(0, TALL / 2.0, -DEEP / 2.0 + 0.03))
	fog.name = "Fog"
	(fog.mesh as QuadMesh).size = Vector2(WIDE - 0.2, TALL)
	var air := ShaderMaterial.new()
	air.shader = load("res://game/props/airport/fog_wall.gdshader") as Shader
	fog.material_override = air
	door = AirportGateDoor.new()
	door.name = "GateDoor"
	door.width = 1.05
	door.closes = true
	door.position = Vector3(0, 0, DEEP / 2.0 - 0.05)
	door.rotation.y = 0.0
	add_child(door)
	_wind = loop("loop_airport_wind", Vector3(0, 1.4, -DEEP / 2.0), -80.0, 12.0)


func _process(delta: float) -> void:
	_wind.volume_db = lerpf(_wind.volume_db, -7.0 if door.is_open else -40.0, 1.0 - exp(-3.0 * delta))
	if door.is_open and not _wind.playing:
		_wind.play(randf() * 3.0)
	elif not door.is_open and _wind.volume_db < -38.0:
		_wind.stop()
