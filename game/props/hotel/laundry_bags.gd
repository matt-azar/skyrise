extends Prop
## Pigeonholes of finished laundry, one for each guest room.

const HOLES: Array[Array] = [
	["2401", "2401. One new nightshirt."], ["2402", "2402. Seven white shirts. Two need buttons."],
	["2403", "2403. Six black towels."], ["2404", "2404. Two bathrobes."],
	["2405", "2405. A green raincoat. It was to be picked up yesterday."], ["2407", "2407. A tablecloth for two, and one napkin."],
	["2501", "2501. A black cape with a red lining."], ["2502", "2502. White gloves, with oil on the fingertips."],
	["2503", "2503. Forty dust sheets."], ["2504", "2504. Two bathrobes."],
	["2505", "2505. Eleven pillowcases and one sock."], ["2506", "2506. A gray dress. The ticket is from 1931."]]

var _parcels: Array[Node3D] = []


func _ready() -> void:
	for i: int in HOLES.size():
		var at := Vector3((i % 4 - 1.5) * 0.44, 0.62 + 0.42 * floorf(i / 4.0), 0.0)
		var parcel := pivot(at)
		_parcels.append(parcel)
		var tint: String = ["#b89468 r0.95", "#ece5d6 r0.95", "#a88458 r0.95"][i % 3]
		rounded(Vector3(0.33, 0.15 + 0.03 * (i % 3), 0.3), 0.03, Vector3(0, 0.09 + 0.015 * (i % 3), 0), tint, parcel)
		box(Vector3(0.012, 0.155 + 0.03 * (i % 3), 0.304), Vector3(0.02, 0.09 + 0.015 * (i % 3), 0), "#7a1c24 r0.9", parcel)
		var card := box(Vector3(0.1, 0.05, 0.002), Vector3(-0.08, 0.1, 0.155), "#f3ead2 r0.9", parcel)
		words(HOLES[i][0], 0.032, Vector3(0, 0, 0.002), Color("5a1420"), "deco", card)
		handle("Laundry for " + String(HOLES[i][0]), Vector3(0.4, 0.34, 0.12), Vector3(0, 0.17, 0.16), func(_player: Player) -> void:
			sound("page", at, -12.0, 0.8)
			Captions.say(self, HOLES[i][1])
			var out := create_tween()
			out.tween_property(parcel, "position:z", 0.12, 0.25).set_trans(Tween.TRANS_SINE)
			out.tween_interval(1.6)
			out.tween_property(parcel, "position:z", 0.0, 0.3).set_trans(Tween.TRANS_SINE), parcel)
	Blocks.light_from_probes(self)
