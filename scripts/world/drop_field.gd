class_name DropField
extends Node3D
## 地面に落ちている丸太をまとめて描く（MultiMesh）。
## 丸太は地図全体で数百本まで落ちていることがあり、1本ずつ描くと描画の呼び出しが数百回（影を入れるとその倍）になって、
## スマホのブラウザでは 3D が描き切れず、空の色だけの画面（青い画面）がちらつく原因になる。
## 跳ねて着地するまでと、拾われて飛んでいく間だけ丸太は自分で描き、地面に止まっている間はここでまとめて描く。

## 画面外の塊を描かないように、奥行き 20m ごとに分けて描く
const CHUNK_DEPTH := 20.0

static var _instance: DropField

var _dirty := false
var _drops: Dictionary = {}  # LogDrop -> true（地面に止まっている丸太）
## 木のID -> [Mesh, Material]
var _protos: Dictionary = {}
var _chunk_batches: Dictionary = {}  # 塊の番号 -> MeshBatch


## 丸太と同じ親に1つだけ作る
static func of(parent: Node) -> DropField:
	if _instance == null or not is_instance_valid(_instance) or _instance.get_parent() != parent:
		_instance = DropField.new()
		parent.add_child(_instance)
	return _instance


func _exit_tree() -> void:
	if _instance == self:
		_instance = null


func add(drop: LogDrop) -> void:
	_drops[drop] = true
	_dirty = true


func remove(drop: LogDrop) -> void:
	if _drops.erase(drop):
		_dirty = true


## いまここで描いている丸太の数（テスト用）
func shown_count() -> int:
	var n := 0
	for key in _chunk_batches:
		n += (_chunk_batches[key] as MeshBatch).shown_count()
	return n


func _process(_delta: float) -> void:
	if _dirty:
		_dirty = false
		_rebuild()


func _rebuild() -> void:
	var parts: Array = []
	var inv := global_transform.affine_inverse()
	for d in _drops:
		var drop := d as LogDrop
		if not is_instance_valid(drop):
			continue
		var proto: Array = _proto(drop.tree_id)
		parts.append([proto[0], proto[1], inv * drop.global_transform * drop.mesh_transform()])
	# 塊ごとに分けた MeshBatch に入れる
	var chunks: Dictionary = {}
	for part in parts:
		var key := floori((part[2] as Transform3D).origin.z / CHUNK_DEPTH)
		if not chunks.has(key):
			chunks[key] = []
		(chunks[key] as Array).append(part)
	_set_chunks(chunks)


func _set_chunks(chunks: Dictionary) -> void:
	for key in _chunk_batches:
		if not chunks.has(key):
			(_chunk_batches[key] as MeshBatch).set_parts([])
	for key in chunks:
		if not _chunk_batches.has(key):
			var b := MeshBatch.new()
			add_child(b)
			_chunk_batches[key] = b
		(_chunk_batches[key] as MeshBatch).set_parts(chunks[key])


func _proto(tree_id: String) -> Array:
	if not _protos.has(tree_id):
		var mi := LogDrop.make_log_mesh(tree_id) as MeshInstance3D
		_protos[tree_id] = [mi.mesh, mi.material_override]
		mi.free()
	return _protos[tree_id]
