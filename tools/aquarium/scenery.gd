extends SceneTree
## Sculpts what stands in the aquarium's tanks. See scripts/scenery.


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(Sculptor.FOLDER)
	var wanted := OS.get_cmdline_user_args()
	for id: String in Sculptor.NAMES:
		if not wanted.is_empty() and id not in wanted:
			continue
		var start := Time.get_ticks_msec()
		var mesh := Sculptor.new().make(id)
		_save(mesh, id)
		var counts := PackedStringArray()
		var total := 0
		for i: int in mesh.get_surface_count():
			var count := mesh.surface_get_array_index_len(i) / 3
			total += count
			counts.append("%s %d" % [mesh.surface_get_name(i), count])
		print("%s: %d triangles (%s), %.1f s" % [id, total, ", ".join(counts), (Time.get_ticks_msec() - start) / 1000.0])
	if wanted.is_empty() or "kelp" in wanted:
		var plant := Sculptor.kelp_plant(7.0, 5)
		_save(plant, "kelp_plant")
		print("kelp_plant: %d triangles" % (plant.surface_get_array_index_len(0) / 3))
	quit()


func _save(mesh: ArrayMesh, id: String) -> void:
	var path := Sculptor.FOLDER + id + ".res"
	var problem := ResourceSaver.save(mesh, path, ResourceSaver.FLAG_COMPRESS)
	if problem != OK:
		push_error("%s was not saved: %s" % [path, error_string(problem)])
