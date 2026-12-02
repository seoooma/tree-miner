extends "res://tools/cloud/probe.gd"
## 何が描画の呼び出し・三角形を食っているかを、施設ごとに隠して差で見る（一時停止して測る）
func _info() -> Vector2i:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func _report(k: int) -> void:
	# 地面に丸太を 150 本落とす（拾われないよう拠点の手前の空き地に）
	for i in 150:
		var d := LogDrop.new()
		d.tree_id = ["pine", "oak", "maple"][i % 3]
		main.add_child(d)
		var t: Vector3 = main.dock.global_position + Vector3(-6.0 + (i % 15) * 0.8, 0.1, 3.0 + floori(i / 15.0) * 0.5)
		d.global_position = t + Vector3(0, 1, 0)
		d._land(t)
	main.player.global_position = Vector3(0, 0, -60)
	await get_tree().create_timer(1.5).timeout
	get_tree().paused = true
	while not main.player.stack.is_full():
		main.player.stack.add({"kind": "log", "tree": ["pine", "oak", "maple"][main.player.stack.size() % 3]})
	main.dock.truck.clear_cargo()
	for i in ShipDock.truck_capacity():
		main.dock.truck.add_cargo(["plank", "log"][i % 2], ["pine", "oak", "maple"][i % 3])
	main.camera.global_position = main.dock.global_position + Vector3(0, 9, 7)
	main.camera.look_at(main.dock.global_position)
	main.camera.set_process(false)
	var base: Vector2i = await _info()
	print("base draws/prims=", base)
	var sun: DirectionalLight3D
	for c in main.get_children():
		if c is DirectionalLight3D: sun = c
	sun.shadow_enabled = false
	print("  no shadow: ", base - await _info())
	sun.shadow_enabled = true
	var held: Array = main.player.stack.items.duplicate()
	while not main.player.stack.is_empty():
		main.player.stack.take(main.player.stack.items[-1]["kind"])
	print("  player stack (%d) : " % held.size(), base - await _info())
	for it in held:
		main.player.stack.add(it)
	for d in get_tree().get_nodes_in_group("drops"):
		d.visible = false
	var field: Node3D = DropField.of(main)
	if field: field.visible = false
	print("  ground logs (%d) : " % get_tree().get_nodes_in_group("drops").size(), base - await _info())
	for d in get_tree().get_nodes_in_group("drops"):
		d.visible = true
	if field: field.visible = true
	var cargo: Array = main.dock.truck.cargo.duplicate()
	main.dock.truck.clear_cargo()
	print("  truck cargo (%d) : " % cargo.size(), base - await _info())
	for it in cargo:
		main.dock.truck.add_cargo(it["kind"], it["tree"])
	for c in main.get_children():
		if not (c is Node3D) or not c.visible or c is DirectionalLight3D or c is ChoppableTree or c is LogDrop or c is MultiMeshInstance3D or c is StaticBody3D: continue
		c.visible = false
		var d: Vector2i = base - await _info()
		c.visible = true
		if d.x > 2 or d.y > 2000:
			print("  ", c.name, " (", c.get_script().get_global_name() if c.get_script() else c.get_class(), ") ", d)
	get_tree().paused = false
