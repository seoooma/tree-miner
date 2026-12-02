class_name Thumbnails
extends Node
## 強化画面のカードに出す小さな画像。ゲーム内のモデル（斧・丸太・作業員・製材所）を
## 起動時に一度だけ画面外の SubViewport で描いて、そのテクスチャを使う。

const SIZE := 192

var _textures: Dictionary = {}


## id ("axe_power" など) のサムネイル。まだ無ければ作る。
func texture_for(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = _render(id)
	return _textures[id]


func _render(id: String) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b8c4d4")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -140, 0)
	sun.light_color = Color("#ffe6c4")
	sun.light_energy = 1.3
	vp.add_child(sun)

	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	var subject := Node3D.new()
	vp.add_child(subject)
	var look := Vector3.ZERO
	var dist := 3.0
	match ("_order" if id.begins_with("order:") else id):
		"_order":
			# 注文の絵: 切る木と、売る品（丸太・板・工房の品）を並べる。id は "order:<kind>:<木のID>"
			var parts := id.split(":")
			var kind := parts[1]
			var tree_id := parts[2]
			var def := GameData.tree_def(tree_id)
			var tree := MeshInstance3D.new()
			tree.mesh = ChoppableTree._build_mesh(def, 0)
			tree.material_override = Mats.tree(false)
			tree.scale = Vector3.ONE * (2.5 / (ChoppableTree.TREE_HEIGHT * float(def.get("scale", 1.0)) * 0.9))
			tree.position = Vector3(-0.55, 0, -0.3)
			subject.add_child(tree)
			var item: Node3D
			if kind == "log":
				item = LogDrop.make_log_mesh(tree_id, 70.0)
				item.scale = Vector3.ONE * 1.8
				item.position = Vector3(0.75, 0.2, 0.55)
			elif kind == "plank":
				item = Sawmill._plank_mesh(tree_id)
				item.scale = Vector3.ONE * 1.4
				item.rotation_degrees.y = 60.0
				item.position = Vector3(0.75, 0.15, 0.55)
			else:
				var recipe := ""
				for r in GameData.recipes:
					if str(r["tree"]) == tree_id:
						recipe = str(r["id"])
				item = Workshop.goods_mesh(recipe)
				item.scale = Vector3.ONE * 1.8
				item.rotation_degrees.y = -20.0
				item.position = Vector3(0.75, 0.0, 0.55)
			subject.add_child(item)
			look = Vector3(0.05, 1.0, 0)
			dist = 5.4
		"axe_power":
			var axe := CharacterRig.make_axe()
			axe.rotation_degrees = Vector3(-60, 90, 0)
			axe.scale = Vector3.ONE * 2.2
			axe.position = Vector3(-0.2, -0.6, 0)
			subject.add_child(axe)
			look = Vector3(0, 0, 0)
			dist = 3.4
		"capacity":
			var pile := Props.log_pile(3, "pine")
			pile.rotation_degrees.y = 75.0
			subject.add_child(pile)
			look = Vector3(0, 0.4, 0)
			dist = 4.6
		"move_speed":
			var rig := CharacterRig.new(1.0)
			rig.set_hat(Color("#f2c230"))
			rig.rotation_degrees.y = 35.0
			subject.add_child(rig)
			rig.set_moving(true)
			look = Vector3(0, 0.6, 0)
			dist = 3.4
		"sawmill":
			var house := Node3D.new()
			Sawmill.build_bench(house)
			house.position = -Sawmill.BENCH_OFFSET
			house.rotation_degrees.y = 200.0
			subject.add_child(house)
			for i in 3:
				var lg := LogDrop.make_log_mesh("pine", 90.0)
				lg.position = Vector3(-2.6, 0.2 + (i % 2) * 0.2, (i - 1) * 0.25)
				house.add_child(lg)
			look = Vector3(0, 0.7, 0)
			dist = 6.5
		"workshop":
			var shop := Node3D.new()
			Workshop.build_bench(shop)
			shop.position = -Workshop.BENCH_OFFSET
			shop.rotation_degrees.y = 200.0
			subject.add_child(shop)
			var chair := Workshop.goods_mesh("chair")
			chair.scale = Vector3.ONE * 1.4
			chair.position = Vector3(1.3, 0.1, 0.4)
			subject.add_child(chair)
			look = Vector3(0, 0.7, 0)
			dist = 5.0
		"lumberjack_axe":
			var rig := CharacterRig.new(1.0)
			rig.set_hat(Color("#f2c230"))
			rig.rotation_degrees.y = 30.0
			rig.position = Vector3(-0.45, 0, 0)
			subject.add_child(rig)
			var axe := CharacterRig.make_axe()
			axe.rotation_degrees = Vector3(-60, 90, 0)
			axe.scale = Vector3.ONE * 1.6
			axe.position = Vector3(0.55, 0.1, 0.1)
			subject.add_child(axe)
			look = Vector3(0, 0.55, 0)
			dist = 4.4
		"lumberjack_capacity":
			var rig := CharacterRig.new(1.0)
			rig.set_hat(Color("#f2c230"))
			rig.rotation_degrees.y = 30.0
			rig.position = Vector3(-0.5, 0, 0)
			subject.add_child(rig)
			var pile := Props.log_pile(2, "pine")
			pile.position = Vector3(0.55, 0, -0.1)
			pile.rotation_degrees.y = 70.0
			subject.add_child(pile)
			look = Vector3(0, 0.55, 0)
			dist = 4.6
		"river":
			var water := MeshInstance3D.new()
			var plane := PlaneMesh.new()
			plane.size = Vector2(2.2, 3.0)
			water.mesh = plane
			water.material_override = LogLine.water_material()
			subject.add_child(water)
			for i in 3:
				var lg := LogDrop.make_log_mesh("pine", 90.0 + i * 20.0)
				lg.scale = Vector3.ONE * 1.5
				lg.position = Vector3(-0.4 + i * 0.4, 0.05, -0.8 + i * 0.8)
				subject.add_child(lg)
			look = Vector3(0, 0, 0)
			dist = 4.4
		"dock":
			var crate := Props.crate(0.7)
			crate.position = Vector3(0.6, 0, -0.2)
			subject.add_child(crate)
			for i in 6:
				var plank := Sawmill._plank_mesh("pine")
				plank.position = Vector3(-0.35, 0.08 + floori(i / 2.0) * 0.17, (i % 2 - 0.5) * 0.34)
				subject.add_child(plank)
			var coin := Fx.cylinder(0.22, 0.06, Color("#ffd84a"), Vector3(-0.35, 0.95, 0), -1.0, 16, false, "metal")
			coin.rotation_degrees.x = 90.0
			subject.add_child(coin)
			look = Vector3(0, 0.4, 0)
			dist = 3.6
		"plank_belt", "conveyor":
			var path: Array[Vector3] = [Vector3(-1.2, 0, 0), Vector3(1.2, 0, 0)]
			Conveyor.build_visual(subject, path)
			for i in 3:
				var item: Node3D = Sawmill._plank_mesh("pine") if id == "plank_belt" else LogDrop.make_log_mesh("pine")
				item.position = Vector3(-0.8 + i * 0.8, 0.44, 0)
				if id == "plank_belt":
					item.rotation_degrees.y = 90.0
				subject.add_child(item)
			look = Vector3(0, 0.3, 0)
			dist = 4.2
		"truck_capacity":
			# 販売のトラック（荷台に板を積んだ姿）
			var truck := SaleTruck.new()
			truck.rotation_degrees.y = -25.0
			subject.add_child(truck)
			for i in 12:
				truck.add_cargo("plank", "pine")
			look = Vector3(0, 1.0, 0)
			dist = 13.5
		"harvester", "hauler":
			var car := Fx.model("res://assets/kenney/car/%s.glb" % Machine.MODELS[id][0])
			car.rotation_degrees.y = -20.0
			subject.add_child(car)
			look = Vector3(0, 0.5, 0)
			dist = 5.2
		_:
			for i in 2:
				var rig := CharacterRig.new(1.0)
				rig.set_hat(Color("#f2c230"))
				rig.position = Vector3(-0.5 + i * 0.9, 0, -0.3 * i)
				rig.rotation_degrees.y = 20.0 - i * 30.0
				subject.add_child(rig)
			look = Vector3(0, 0.6, 0)
			dist = 4.4
	var dir := Vector3(0.55, 0.5, 1.0).normalized()
	cam.look_at_from_position(look + dir * dist, look, Vector3.UP)
	# 一度描いたら画像に写して、描画用の SubViewport は捨てる（MSAA 付きの描画用バッファを
	# カードの数だけ持ち続けると、スマホでは GPU のメモリを無駄に使う）
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var tex := ImageTexture.create_from_image(img)
	_copy_when_drawn(vp, tex)
	return tex


func _copy_when_drawn(vp: SubViewport, tex: ImageTexture) -> void:
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		return
	var img := vp.get_texture().get_image()
	if img:
		tex.set_image(img)
	vp.queue_free()
