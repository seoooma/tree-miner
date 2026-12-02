class_name MeshBatch
extends Node3D
## 同じ見た目の物（背負った丸太・トラックの積み荷など）を MultiMesh でまとめて描く入れ物。
## 1個ずつ MeshInstance3D で描くと、数十個積むだけで描画の呼び出し（と影の描画）が数十回増え、
## スマホのブラウザでは画面が描き切れなくなる。メッシュとマテリアルが同じ物を1回で描く。

## 影を落とすか。背負った山・荷台の積み荷・地面の丸太は小さく、影は持ち主や荷台の影に紛れるので落とさない
## （影の描画は、影を落とす物をもう一度すべて描くので、重さがほぼ倍になる）
var cast_shadows := false

var _mmis: Dictionary = {}  # "メッシュID/マテリアルID" -> MultiMeshInstance3D


## 並べる物を入れ替える。visuals は MeshInstance3D（このノードから見た transform を設定済み、ツリーには入れない）。
## 渡した MeshInstance3D はここで解放する。
func set_items(visuals: Array) -> void:
	var parts: Array = []
	for v in visuals:
		var mi := v as MeshInstance3D
		parts.append([mi.mesh, mi.material_override, mi.transform])
		mi.free()
	set_parts(parts)


## 並べる物を入れ替える。parts は [Mesh, Material（無ければ null）, このノードから見た Transform3D] の配列。
func set_parts(parts: Array) -> void:
	var groups: Dictionary = {}  # key -> [mesh, material, [Transform3D...]]
	for part in parts:
		var mesh: Mesh = part[0]
		var mat: Material = part[1]
		var key := "%d/%d" % [mesh.get_instance_id(), mat.get_instance_id() if mat else 0]
		if not groups.has(key):
			groups[key] = [mesh, mat, []]
		(groups[key][2] as Array).append(part[2])
	for key in _mmis:
		if not groups.has(key):
			(_mmis[key] as MultiMeshInstance3D).multimesh.instance_count = 0
	for key in groups:
		var g: Array = groups[key]
		if not _mmis.has(key):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = g[0]
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.material_override = g[1]
			if not cast_shadows:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mmi)
			_mmis[key] = mmi
		var xfs: Array = g[2]
		var multi: MultiMesh = (_mmis[key] as MultiMeshInstance3D).multimesh
		multi.instance_count = xfs.size()
		for k in xfs.size():
			multi.set_instance_transform(k, xfs[k])


## いま描いている数（テスト用）
func shown_count() -> int:
	var n := 0
	for key in _mmis:
		n += (_mmis[key] as MultiMeshInstance3D).multimesh.instance_count
	return n
