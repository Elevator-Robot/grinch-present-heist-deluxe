extends RefCounted

const SNOW = Color("#cfdeeb")
const CREAM = Color("#ffe1aa")
const OAK = Color("#633948")
const GOLD = Color("#ffb439")
const PINE = Color("#186358")
const BERRY = Color("#df3953")

var sails: MeshInstance3D
var _surface := SurfaceTool.new()
var _frame := Transform3D.IDENTITY
var _offset := 0

# Batch the painted pieces into one draw per rigid part. A local frame lets
# us repeat the same arrangement around an axle or around the mill wall.
func _begin():
	_frame = Transform3D.IDENTITY
	_offset = 0
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func _part(mesh: PrimitiveMesh, at: Vector3, color: Color, tilt: Vector3):
	var source := mesh.surface_get_arrays(0)
	var pose := _frame * Transform3D(Basis.from_euler(tilt), at)
	_surface.set_color(color)
	var vertices: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	var normal_basis := pose.basis.inverse().transposed()
	for i in vertices.size():
		_surface.set_normal((normal_basis * normals[i]).normalized())
		_surface.add_vertex(pose * vertices[i])
	for i in source[Mesh.ARRAY_INDEX]:
		_surface.add_index(_offset + i)
	_offset += vertices.size()

func _finish() -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color("#f8f3ff")
	material.roughness = 0.81
	material.vertex_color_is_srgb = true
	var item := MeshInstance3D.new()
	item.mesh = _surface.commit()
	item.material_override = material
	return item

func _box(at: Vector3, size: Vector3, color: Color, tilt := Vector3.ZERO):
	var mesh := BoxMesh.new()
	mesh.size = size
	_part(mesh, at, color, tilt)

func _taper(at: Vector3, base: float, top: float, height: float, color: Color, tilt := Vector3.ZERO):
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = base
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 24
	_part(mesh, at, color, tilt)

func _oval(at: Vector3, radius: float, height: float, color: Color, tilt := Vector3.ZERO):
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh.radius = radius
	mesh.height = height
	_part(mesh, at, color, tilt)

func mill(_game) -> Node3D:
	_begin()
	# Planked sides slope inwards above a low stone footing.
	_taper(Vector3(0, 1.1, 0), 0.91, 0.62, 2.2, Color("#ce834d"))
	_taper(Vector3(0, 0.1, 0), 0.91, 0.91, 0.2, OAK)
	for i in 13:
		var radius := 0.89 - 0.0185 * i
		_taper(Vector3(0, 0.27 + i * 0.14, 0), radius + 0.013, radius - 0.009, 0.135, CREAM.darkened(0.045 * (i % 3)))
	_taper(Vector3(0, 1.45, 0), 0.77, 0.76, 0.155, BERRY)
	_taper(Vector3(0, 2.13, 0), 0.69, 0.84, 0.2, OAK)
	_taper(Vector3(0, 2.57, 0), 0.89, 0.1, 0.74, PINE)
	_taper(Vector3(0, 2.58, 0), 0.81, 0.29, 0.4, SNOW)
	_taper(Vector3(0, 2.829, 0), 0.545, 0.07, 0.27, PINE)
	_taper(Vector3(0, 2.89, 0), 0.43, 0.06, 0.22, SNOW)
	_oval(Vector3(0, 3.04, 0), 0.093, 0.186, GOLD)
	for i in 24:
		_frame.basis = Basis(Vector3.UP, i * TAU / 24)
		_oval(Vector3(0, 2.37, 0.733), 0.134, 0.198 + 0.064 * sin(4.2 * i), SNOW)
		_box(Vector3(0, 1.45, 0.762), Vector3(0.076, 0.076, 0.021), GOLD, Vector3.BACK * PI / 4)
		_frame.basis *= Basis(Vector3.RIGHT, -0.13)
		if i % 3 == 0:
			_box(Vector3(0, 1.824, 0.918), Vector3(0.097, 0.55, 0.061), OAK)
			_oval(Vector3(0, 1.852, 0.984), 0.06, 0.153, GOLD)
		elif i % 2 == 1:
			_box(Vector3(0, 0.155, 0.887), Vector3(0.375, 0.084, 0.079), Color("#915347"))
		if i == 0:
			_mill_door()
		elif i % 6 == 3:
			_porthole(0.822, 0.907, 0.221)
			_box(Vector3(0, 0.56, 0.904), Vector3(0.506, 0.067, 0.167), OAK)
			for x in [-0.145, 0.0, 0.145]:
				_oval(Vector3(x, 0.593, 0.945), 0.095, 0.083, SNOW)
	var tower := _finish()
	_begin()
	_taper(Vector3(0, 0, -0.16), 0.13, 0.13, 0.62, OAK, Vector3.RIGHT * PI / 2)
	_taper(Vector3(0, 0, 0.068), 0.216, 0.183, 0.11, PINE, Vector3.RIGHT * PI / 2)
	_oval(Vector3(0, 0, 0.134), 0.137, 0.274, GOLD)
	for i in 4:
		_frame.basis = Basis(Vector3.BACK, PI / 4 + i * PI / 2)
		_box(Vector3(0, 0.74, 0), Vector3(0.092, 1.48, 0.093), OAK)
		_box(Vector3(0, 0.817, 0.048), Vector3(0.026, 1.226, 0.013), Color("#a55745"))
		_box(Vector3(0.33, 0.941, 0.012), Vector3(0.054, 1.06, 0.042), OAK, Vector3.BACK * -0.102)
		for j in 6:
			var w := 0.306 + 0.021 * j
			var y := 0.476 + j * 0.18
			_box(Vector3(0.5 * w, y, -0.018), Vector3(w, 0.17, 0.052), CREAM if j % 2 else BERRY)
			_oval(Vector3(0, y, 0.048), 0.029, 0.058, GOLD)
			_oval(Vector3(w - 0.028, y, 0.042), 0.025, 0.05, GOLD)
	sails = _finish()
	sails.position = Vector3(0, 2.04, 1.05)
	tower.add_child(sails)
	return tower

func _porthole(y: float, z: float, radius: float):
	var tilt := Vector3.RIGHT * PI / 2
	_taper(Vector3(0, y, z), radius, radius, 0.072, OAK, tilt)
	_taper(Vector3(0, y, z + 0.04), radius * 0.81, radius * 0.81, 0.04, GOLD, tilt)
	_box(Vector3(0, y, z + 0.063), Vector3(radius * 1.66, 0.029, 0.015), OAK)
	_box(Vector3(0, y, z + 0.063), Vector3(0.029, radius * 1.66, 0.015), OAK)

func _mill_door():
	# Fit painted boards under a curved lintel.
	_box(Vector3(0, 0.423, 0.887), Vector3(0.624, 0.63, 0.078), OAK)
	_taper(Vector3(0, 0.706, 0.887), 0.311, 0.311, 0.077, OAK, Vector3.RIGHT * PI / 2)
	for n in 7:
		var x := (n - 3) * 0.072
		var h := 0.609 + sqrt(0.253 * 0.253 - x * x)
		_box(Vector3(x, 0.111 + h * 0.5, 0.922), Vector3(0.069, h, 0.05), PINE.lightened(0.066 * (n % 2)))
	_porthole(0.729, 0.945, 0.156)
	_oval(Vector3(0.167, 0.436, 0.967), 0.047, 0.094, GOLD)
	for i in 13:
		var pos := Vector2.from_angle(i * PI / 12) * 0.297
		_oval(Vector3(pos.x, 0.731 + pos.y, 0.898), 0.064, 0.084, SNOW if i % 5 else BERRY)

func stall(_game, index: int) -> Node3D:
	_begin()
	var fabric: Color = [BERRY, Color("#26b69a"), Color("#9661bf")][index]
	_box(Vector3(0, 0.23, 0), Vector3(1.5, 0.46, 0.94), OAK)
	for i in 9:
		var slat := fabric.lightened(0.08 * (i % 2))
		_box(Vector3((i - 4) * 0.164, 0.236, 0.47), Vector3(0.157, 0.33, 0.042), slat)
	_box(Vector3(0, 0.492, 0), Vector3(1.53, 0.09, 0.998), CREAM)
	for x in [-0.67, 0.67]:
		for z in [-0.394, 0.394]:
			_taper(Vector3(x, 0.9, z), 0.062, 0.046, 0.77, OAK)
			for y in [0.6, 1.12]:
				_oval(Vector3(x, y, z), 0.076, 0.094, GOLD)
		_oval(Vector3(x, 0.055, 0.42), 0.122, 0.11, SNOW)
	for i in 17:
		var y := 0.39 - 0.139 * absf(sin(i * PI / 8))
		var leaf := PINE.lightened(0.14 * (i % 2))
		_oval(Vector3((i - 8) * 0.084, y, 0.51), 0.064, 0.136, leaf)
		if i % 4 == 0:
			_oval(Vector3((i - 8) * 0.084, y - 0.017, 0.557), 0.044, 0.088, GOLD)
	match index:
		0: _peppermints()
		1: _bakery()
		2: _toyshop(fabric)
	return _finish()

func _peppermints():
	# A bent roll-top awning and oversized pinwheel candy.
	for i in 9:
		var x := (i - 4) * 0.167
		var stripe := BERRY if i % 2 == 0 else CREAM
		for j in 6:
			var tilt := (j - 2.5) * 0.31
			_box(Vector3(x, 0.915 + 0.62 * cos(tilt), 0.62 * sin(tilt)), Vector3(0.168, 0.084, 0.218), stripe, Vector3.RIGHT * tilt)
		_oval(Vector3(x, 1.245, 0.51), 0.089, 0.265, stripe)
		_oval(Vector3(x, 1.564, 0), 0.127, 0.143, SNOW)
	_frame.origin = Vector3(0, 1.802, 0.092)
	_taper(Vector3.ZERO, 0.283, 0.283, 0.135, BERRY, Vector3.RIGHT * PI / 2)
	for i in 6:
		for j in 5:
			_frame.basis = Basis(Vector3.BACK, i * TAU / 6 + j * 0.16)
			_oval(Vector3(0, 0.051 + j * 0.043, 0.071), 0.03 + 0.007 * j, 0.088, CREAM)
	_frame = Transform3D.IDENTITY
	for i in 4:
		var x := (i - 1.5) * 0.29
		var filling: Color = [GOLD, BERRY, Color("#58cbd8"), Color("#ed7398")][i]
		_taper(Vector3(x, 0.64, 0.29), 0.106, 0.122, 0.214, filling)
		_oval(Vector3(x, 0.75, 0.29), 0.122, 0.093, SNOW)
		for j in 2:
			var stick := Vector3(x - 0.04 + j * 0.083, 0.833 + 0.049 * j, 0.28)
			_taper(stick, 0.031, 0.031, 0.223, CREAM)
			for y in [-0.031, 0.058]:
				_taper(stick + Vector3.UP * y, 0.032, 0.032, 0.045, filling)

func _bakery():
	# Thick gingerbread gable with snow icing and gumdrops.
	for side in [-1, 1]:
		var tilt: Vector3 = Vector3.BACK * -side * 0.48
		_box(Vector3(side * 0.385, 1.486, 0), Vector3(0.908, 0.181, 1.005), OAK, tilt)
		_box(Vector3(side * 0.385, 1.576, 0), Vector3(0.908, 0.136, 1.036), SNOW, tilt)
		for j in 6:
			var x := j * 0.14
			_oval(Vector3(x * side, 1.719 - x * 0.52, 0.49), 0.084, 0.192, SNOW)
			_oval(Vector3(x * side, 1.667 - x * 0.52, 0.562), 0.042, 0.092, BERRY if j % 2 else GOLD)
	for i in 7:
		_oval(Vector3(0, 1.756, (i - 3) * 0.137), 0.106, 0.136, SNOW)
	# A gingerbread mascot on the fascia.
	_taper(Vector3(0, 1.703, 0.603), 0.233, 0.233, 0.115, Color("#cf7138"), Vector3.RIGHT * PI / 2)
	for side in [-1, 1]:
		_oval(Vector3(side * 0.083, 1.743, 0.667), 0.027, 0.066, OAK)
		_oval(Vector3(side * 0.137, 1.664, 0.668), 0.037, 0.071, BERRY)
		_oval(Vector3(side * 0.056, 1.463, 0.617), 0.057, 0.17, PINE, Vector3.BACK * side)
	for i in 9:
		var x := (i - 4) * 0.019
		_oval(Vector3(x, 1.612 + x * x * 6.5, 0.663), 0.017, 0.034, CREAM)
	for i in 3:
		var x := (i - 1) * 0.36
		_taper(Vector3(x, 0.618, 0.26), 0.098, 0.151, 0.166, Color("#d17442"))
		for j in 3:
			var frosting: Color = [CREAM, Color("#f7a1b8"), SNOW][i]
			_oval(Vector3(x, 0.744 + j * 0.059, 0.26), 0.158 - 0.04 * j, 0.126, frosting)
		_oval(Vector3(x, 0.94, 0.26), 0.054, 0.108, BERRY)

func _toyshop(fabric: Color):
	# Scalloped canvas tent, cinched at the peak with a pair of bow loops.
	_frame.basis = Basis.from_scale(Vector3(0.935, 1, 0.605))
	_taper(Vector3(0, 1.411, 0), 0.868, 0.377, 0.323, fabric)
	_taper(Vector3(0, 1.667, 0), 0.412, 0.101, 0.302, fabric.lightened(0.15))
	_taper(Vector3(0, 1.562, 0), 0.471, 0.371, 0.069, SNOW)
	for i in 22:
		var angle := i * TAU / 22
		var edge := Vector3(sin(angle), 0, cos(angle)) * 0.794
		_oval(edge + Vector3.UP * 1.233, 0.124, 0.17, fabric.darkened(0.23))
		if i % 2 == 0:
			_oval(edge + Vector3.UP * 1.142, 0.053, 0.136, GOLD)
	_frame = Transform3D.IDENTITY
	for side in [-1, 1]:
		_oval(Vector3(side * 0.115, 1.87, 0), 0.107, 0.315, GOLD, Vector3.BACK * -side * 0.95)
		_oval(Vector3(side * 0.143, 1.878, 0.059), 0.068, 0.18, Color("#c7702d"), Vector3.BACK * -side * 0.95)
		var x: float = side * 0.412
		var paper := BERRY if side == 1 else PINE
		_box(Vector3(x, 0.68, 0.23), Vector3(0.305, 0.294, 0.28), paper)
		_box(Vector3(x, 0.689, 0.23), Vector3(0.064, 0.313, 0.293), CREAM)
		_box(Vector3(x, 0.765, 0.23), Vector3(0.31, 0.054, 0.293), GOLD)
	_oval(Vector3(0, 1.84, 0.069), 0.082, 0.165, GOLD)
	# Button-eyed bear peeking between parcels.
	_frame.origin = Vector3(0, -0.036, 0.09)
	var plush := Color("#e89c5e")
	_oval(Vector3(0, 0.696, 0.235), 0.147, 0.305, plush)
	_oval(Vector3(0, 0.926, 0.237), 0.181, 0.308, plush)
	for side in [-1, 1]:
		_oval(Vector3(side * 0.13, 1.036, 0.244), 0.073, 0.145, plush)
		_oval(Vector3(side * 0.118, 0.65, 0.345), 0.081, 0.157, CREAM)
		_oval(Vector3(side * 0.073, 0.964, 0.396), 0.023, 0.051, OAK)
	_oval(Vector3(0, 0.894, 0.404), 0.084, 0.11, CREAM)
	_oval(Vector3(0, 0.917, 0.48), 0.034, 0.045, OAK)

func bell(_game) -> Node3D:
	_begin()
	_box(Vector3(0, 0.08, 0), Vector3(0.4, 0.16, 0.4), OAK)
	_box(Vector3(0, 0.18, 0), Vector3(0.39, 0.065, 0.39), SNOW)
	_box(Vector3(0, 0.675, -0.115), Vector3(0.132, 1.04, 0.135), PINE)
	for j in 5:
		_box(Vector3(0, 0.29 + j * 0.18, -0.115), Vector3(0.144, 0.06, 0.144), BERRY)
	_box(Vector3(0, 1.21, 0.031), Vector3(0.52, 0.085, 0.374), OAK)
	_box(Vector3(0, 1.288, 0.031), Vector3(0.54, 0.089, 0.39), SNOW)
	for x in [-0.182, 0.0, 0.182]:
		_oval(Vector3(x, 1.272, 0.185), 0.086, 0.116, SNOW)
	for side in [-1, 1]:
		_oval(Vector3(side * 0.108, 1.163, 0.211), 0.076, 0.214, BERRY, Vector3.BACK * -side * 1.18)
	_oval(Vector3(0, 1.16, 0.248), 0.057, 0.114, GOLD)
	var post := _finish()
	_begin()
	_oval(Vector3(0, -0.142, 0), 0.157, 0.277, GOLD)
	_taper(Vector3(0, -0.217, 0), 0.174, 0.154, 0.172, GOLD)
	_taper(Vector3(0, -0.235, 0), 0.17, 0.167, 0.021, Color("#ffdf78"))
	_taper(Vector3(0, -0.318, 0), 0.224, 0.173, 0.071, Color("#ea8021"))
	_taper(Vector3(0, -0.363, 0), 0.23, 0.23, 0.041, Color("#ffdf78"))
	_oval(Vector3(0, -0.395, 0), 0.063, 0.155, OAK)
	var chime := _finish()
	chime.name = "Chime"
	chime.position = Vector3(0, 1.16, 0.154)
	post.add_child(chime)
	return post
