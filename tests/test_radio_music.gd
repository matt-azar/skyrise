extends TestSuite
## Every record at the radio station can be played, runs a sensible time, and says who made it.

const MUSIC := "res://art/music/radio/%s.ogg"


func test_every_radio_music_record_plays_and_is_credited() -> void:
	var records: Array = Building.read_json("res://data/radio/records.json").get("records", [])
	check(records.size() >= 16, "only %d records" % records.size())
	var ledger := FileAccess.get_file_as_string("res://docs/assets.csv")
	var seen: Dictionary[String, bool] = {}
	var old := 0
	for record: Dictionary in records:
		var slug := String(record.get("slug", ""))
		check(not slug.is_empty() and not seen.has(slug), "a record has no name of its own: " + slug)
		seen[slug] = true
		for key: String in ["title", "artist", "label", "credit"]:
			check(not String(record.get(key, "")).is_empty(), "%s has no %s" % [slug, key])
		check((record.get("colors", []) as Array).size() == 3, slug + " needs three colors")
		check(ledger.contains("art/music/radio/%s.ogg," % slug), slug + " is not in docs/assets.csv")
		if not ResourceLoader.exists(MUSIC % slug):
			check(false, slug + " has no music")
			continue
		var music := load(MUSIC % slug) as AudioStreamOggVorbis
		var seconds := music.get_length()
		check(seconds > 60.0 and seconds < 175.0, "%s runs %.0f seconds" % [slug, seconds])
		check(not music.loop, slug + " repeats by itself")
		if int(record.get("speed", 33)) == 78:
			old += 1
			var year := int(record.get("year", 0))
			check(year > 1900 and year <= 1925, "%s is from %d" % [slug, year])
			check(String(record.credit).contains(str(year)), slug + " does not credit its year")
	check(old == 4, "%d records from the 1920s" % old)


func test_radio_music_jingles_are_short() -> void:
	for wanted: Array in [["radio_jingle_1", 6.0], ["radio_jingle_2", 3.0], ["radio_jingle_3", 8.5], ["radio_applause", 10.0]]:
		var seconds := Sounds.stream(String(wanted[0])).get_length()
		check(seconds > 1.0 and seconds < float(wanted[1]), "%s runs %.1f seconds" % [wanted[0], seconds])
