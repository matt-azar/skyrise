extends HospitalConsultingProp
## Three pipes. Dr. Farrow gave up smoking in 1949. They blow bubbles.

var _pipes: Array[MeshInstance3D] = []


func _ready() -> void:
	for i: int in 3:
		var pipe := part(HospitalConsultingPipe.shape(["#4a2412 r0.3", "#7a4a26 r0.35", "#1c1a19 r0.3"][i]), Vector3(-0.075 + i * 0.075, 0.052, 0.03))
		pipe.rotation = Vector3(-0.55, 0, 0)
		_pipes.append(pipe)
	handle("Take a pipe", Vector3(0.28, 0.2, 0.18), Vector3(0, 0.1, 0.02), func(player: Player) -> void:
		sound("hospital_consulting_plaster_on", Vector3(0, 0.08, 0), -16.0, 1.6)
		if Hands.has(self, "hospital_consulting_pipe"):
			Hands.of(player).discard()
		else:
			Hands.of(player).take(HospitalConsultingPipe.new()))
