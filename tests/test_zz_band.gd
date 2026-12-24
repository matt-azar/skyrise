extends "res://tests/test_jazz_band.gd"

const OUT := "/tmp/band/"
const LOOK: Dictionary[String, Array] = {
	"front": [Vector3(0.4, 1.67, 11.0), -90.0, 4.0], "horns": [Vector3(3.0, 2.0, 11.2), -140.0, -14.0], "drums": [Vector3(4.9, 2.1, 10.7), -115.0, -18.0],
	"piano": [Vector3(6.2, 2.27, 7.7), 160.0, -16.0], "side": [Vector3(3.6, 2.2, 14.6), -20.0, -14.0], "bass": [Vector3(5.6, 2.2, 9.2), -100.0, -8.0],
	"list": [Vector3(2.7, 1.67, 11.7), -90.0, 0.0], "steps": [Vector3(4.6, 1.67, 6.0), -150.0, -12.0], "guitar": [Vector3(5.6, 2.2, 13.2), -110.0, -14.0],
}


func _snap(name_: String) -> void:
	for i: int in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OUT + name_ + ".jpg", 0.9)


func test_zz_look() -> void:
	var band := await _enter("BandMusic") as LullBand
	var only := OS.get_environment("LOOK")
	for id: String in LOOK:
		if only.is_empty() or id in only:
			var look: Array = LOOK[id]
			game.player.place((look[0] as Vector3) - Vector3(0, Player.STAND_HEIGHT - Player.EYE_BELOW_TOP, 0), deg_to_rad(look[1]), deg_to_rad(look[2]))
			await _snap(id)
	band.play("royal_garden_blues")
	band.clock = LullTunes.seconds_at(band.about(band.tune), 31.0 * 4.0)
	for place: String in ["Trumpet", "Tenor", "Clarinet", "Trombone", "Guitar", "Bass", "Drums", "Piano", "Microphone"]:
		if not only.is_empty() and ("sit" + place) not in only:
			continue
		var station := (await _enter("Band" + place)).get_node(^"Station") as PropStation
		game.player.place(game.floors.floor_root.to_global(Vector3(5.6, 0.62, 10.9)))
		station.use(game.player)
		for i: int in 70:
			await get_tree().process_frame
		_key(KEY_S, true)
		await _snap("sit" + place)
		_key(KEY_S, false)
		station.leave()
		await get_tree().create_timer(0.6).timeout
	if only.is_empty() or "raid" in only:
		Lull.of(band).throw_lever()
		await get_tree().create_timer(4.0).timeout
		for id: String in ["front", "drums"]:
			var look: Array = LOOK[id]
			game.player.place((look[0] as Vector3) - Vector3(0, Player.STAND_HEIGHT - Player.EYE_BELOW_TOP, 0), deg_to_rad(look[1]), deg_to_rad(look[2]))
			await _snap("raid_" + id)
