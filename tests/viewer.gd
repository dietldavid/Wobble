extends SceneTree
## Zeigt gebackene Modelle nebeneinander und speichert shots/modelle_*.png.

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://shots")
	_run.call_deferred()


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.75, 0.9)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.fov = 35
	var sheets := [["klecks_head", "klecks_body", "klecks_arm", "klecks_foot"], ["gummidrop", "knacker", "spritzer", "brummer"],
		["baronesse_body", "baronesse_head", "baronesse_arm", "konditor"], ["strawberry", "cupcake", "bear", "brummer_wing"]]
	for s in sheets.size():
		var row := Node3D.new()
		world.add_child(row)
		for i in 4:
			var mesh := load("res://models/%s.res" % sheets[s][i]) as Mesh
			var box := mesh.get_aabb()
			for view in 2:
				var mi := MeshInstance3D.new()
				mi.mesh = mesh
				var m := ShaderMaterial.new()
				m.shader = load("res://shaders/candy.gdshader")
				mi.set_instance_shader_parameter("tint", Color(0.9, 0.2, 0.4))
				mi.material_override = m
				var k := 1.7 / box.get_longest_axis_size()
				mi.scale = Vector3.ONE * k
				mi.rotation.y = 0.45 if view == 0 else 2.7
				mi.position = Vector3((i - 1.5) * 2.0, (0.95 if view == 0 else -0.95) - box.get_center().y * k, 0)
				row.add_child(mi)
		cam.position = Vector3(0, 0.6, 7.2)
		cam.look_at(Vector3.ZERO)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://shots/modelle_%d.png" % s)
		row.free()
	quit()
