class_name Puppet
extends RefCounted
## Moves a one-piece body by its bones. Each bone gets a plain Node3D handle; turn the handles, then call pull().

var bones := {}  # name: handle
var _skeleton: Skeleton3D
var _root: Node3D
var _bind: Array[Transform3D] = []  # from handle space to bone space, at rest
var _handles: Array[Node3D] = []

func _init(model: Node3D) -> void:
	_root = model
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.lod_bias = 6.0  # faces are small, so keep their full detail
	var up := _relative(_skeleton)
	for i in _skeleton.get_bone_count():
		var rest := up * _skeleton.get_bone_global_rest(i)
		var h := Node3D.new()
		h.name = _skeleton.get_bone_name(i)
		h.position = rest.origin
		_root.add_child(h)
		bones[_skeleton.get_bone_name(i)] = h
		_handles.append(h)
		_bind.append(Transform3D(Basis.IDENTITY, rest.origin).affine_inverse() * rest)

func _relative(n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var at: Node = n
	while at != _root:
		t = (at as Node3D).transform * t
		at = at.get_parent()
	return t

func pull() -> void:
	var down := _relative(_skeleton).affine_inverse()
	for i in _handles.size():
		var t := down * _relative(_handles[i]) * _bind[i]
		_skeleton.set_bone_pose_position(i, t.origin)
		_skeleton.set_bone_pose_rotation(i, t.basis.orthonormalized().get_rotation_quaternion())
		_skeleton.set_bone_pose_scale(i, t.basis.get_scale())
