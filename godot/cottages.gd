extends RefCounted

# The village is viewed from +Z. Extrude illustrated outlines along Z and
# batch each model into just two surfaces, painted timber and lit glass.
const SNOW = Color("#b8d3e7")
const CREAM = Color("#ffe1aa")
const OAK = Color("#633948")
const GOLD = Color("#ffc455")
const PINE = Color("#186358")
const BERRY = Color("#df3953")
const GLASS = Color("#ffca56")
const BULBS = [Color("#fff29b"), Color("#ff6880"), Color("#6effeb")]
const SIDING = [Color("#d7473d"), Color("#24b3b7"), Color("#9460bd")]
const DOORS = [Color("#20645e"), Color("#aa354b"), Color("#545193")]

var paint: SurfaceTool
var glow: SurfaceTool
var models := {}

func _begin():
	paint = SurfaceTool.new()
	glow = SurfaceTool.new()
	for surface in [paint, glow]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		surface.set_smooth_group(-1)
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 0.85
		if surface == glow:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		surface.set_material(material)

func _finish(key: String) -> MeshInstance3D:
	if not models.has(key):
		var mesh := ArrayMesh.new()
		for surface in ([paint] if key == "sleigh" else [paint, glow]):
			surface.generate_normals()
			surface.index()
			surface.commit(mesh)
		models[key] = mesh
	var model := MeshInstance3D.new()
	model.mesh = models[key]
	return model

func _shape(path: PackedVector2Array, z: float, depth: float, color: Color, lit := false):
	var surface := glow if lit else paint
	surface.set_color(color if lit else color.darkened(0.09))
	if Geometry2D.is_polygon_clockwise(path):
		path.reverse()
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	var bounds := Rect2(path[0], Vector2.ZERO)
	for p in path:
		front.append(Vector3(p.x, p.y, z + depth * 0.5))
		back.append(Vector3(p.x, p.y, z - depth * 0.5))
		bounds = bounds.expand(p)
	var tris := Geometry2D.triangulate_polygon(path)
	for i in range(0, tris.size(), 3):
		for j in range(3):
			var v := front[tris[i + 2 - j]]
			var t := (v.y - bounds.position.y) / bounds.size.y
			if color == GLASS:
				surface.set_color(Color("#ff8b35").lerp(Color("#fff5a4"), t))
			elif not lit:
				surface.set_color(color.darkened(0.21 - t * 0.21))
			surface.add_vertex(v)
		surface.set_color(color)
		for j in range(3):
			surface.add_vertex(back[tris[i + j]])
	for i in range(path.size()):
		if not lit:
			var slope := (path[i] - path[i - 1]).normalized()
			surface.set_color(color.darkened(0.17 + 0.12 * slope.y))
		for v in [back[i - 1], front[i - 1], front[i], back[i - 1], front[i], back[i]]:
			surface.add_vertex(v)

func _panel(x: float, y: float, w: float, h: float, z: float, depth: float, color: Color, lit := false):
	var dx := Vector2(w * 0.5, 0)
	var dy := Vector2(0, h * 0.5)
	var p := Vector2(x, y)
	_shape([p - dx - dy, p + dx - dy, p + dx + dy, p - dx + dy], z, depth, color, lit)

func _oval(p: Vector2, rx: float, ry: float, z: float, depth: float, color: Color, lit := false):
	var path := PackedVector2Array()
	for i in range(12):
		path.append(p + Vector2.from_angle(i * TAU / 12) * Vector2(rx, ry))
	_shape(path, z, depth, color, lit)

func _stroke(path: PackedVector2Array, width: float, z: float, depth: float, color: Color):
	for outline in Geometry2D.offset_polyline(path, width / 2, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		_shape(outline, z, depth, color)

# Turn a radius/height outline around Y. Successive rings let the roof,
# lanterns and icing wrap around the corners, including the back.
func _turn(x: float, z: float, profile: Array, color: Color, depth := 1.0, facets := 20, stripe := 0.0):
	for i in facets:
		var a := TAU * i / facets
		var b := TAU * (i + 1) / facets
		var e := Vector3(sin(a), 0, cos(a) * depth)
		var f := Vector3(sin(b), 0, cos(b) * depth)
		var origin := Vector3(x, 0, z)
		paint.set_color(color.darkened(0.06 + (i % 2) * stripe))
		for j in range(1, profile.size()):
			var p: Vector2 = profile[j - 1]
			var q: Vector2 = profile[j]
			var v := origin + Vector3.UP * p.y
			var w := origin + Vector3.UP * q.y
			if p.x > 0:
				for point in [v + p.x * e, w + q.x * e, v + p.x * f]:
					paint.add_vertex(point)
			if q.x > 0:
				for point in [w + q.x * e, w + q.x * f, v + p.x * f]:
					paint.add_vertex(point)

func _star(p: Vector2, radius: float, z: float, color: Color, lit := false):
	var path := PackedVector2Array()
	for i in 10:
		var v := Vector2.from_angle(i * PI / 5 + PI / 2)
		path.append(p + v * radius * (1.0 if i % 2 == 0 else 0.5))
	_shape(path, z, radius * 0.42, color, lit)

func house(_game, index: int, cleared: bool) -> Node3D:
	var key := str(index, "_", cleared)
	if models.has(key):
		return _finish(key)
	_begin()
	var wall: Color = SIDING[index]
	var door: Color = DOORS[index]
	var glass := Color("#364267") if cleared else GLASS
	_panel(0, 0.65, 2, 1.3, 0, 1.6, wall)
	_panel(0, 0.09, 2, 0.18, 0, 1.61, OAK)
	# Alternate planks and paint the grain in long tapered strokes.
	for row in range(6):
		var y := 0.25 + row * 0.19
		var hue := wall.lightened(0.08 * (row % 2))
		_panel(0, y, 1.98, 0.174, 0.8, 0.025, hue)
		for side in [-1, 1]:
			var p := Vector2(side * 0.62, y - 0.04)
			_shape([p - Vector2(0.32, 0), p + Vector2(0.27, 0.024), p + Vector2(0.03, 0.029)], 0.815, 0.009, hue.darkened(0.22))
	_entry(door, cleared)
	match index:
		0: _chalet(wall, glass, cleared)
		1: _bakery(wall, glass)
		2: _observatory(wall, glass, cleared)
	return _finish(key)

func _chalet(wall: Color, glass: Color, cleared: bool):
	# Carved gable, flared rafters and a deep gallery.
	var beam := Color("#aa5437")
	var ridge := [Vector2(-1.186, 1.52), Vector2(-0.8, 1.73), Vector2(-0.24, 2.42),
		Vector2(-0.125, 2.485), Vector2(0.11, 2.385), Vector2(0.73, 1.81), Vector2(1.17, 1.66)]
	_shape([Vector2(-1, 1.24), Vector2(-1, 1.67), Vector2(-0.115, 2.534), Vector2(1, 1.75), Vector2(1, 1.24)], 0, 1.6, wall)
	_stroke(ridge, 0.266, 0, 1.992, OAK)
	_stroke(ridge, 0.166, 0.993, 0.089, beam)
	var snow := PackedVector2Array()
	for point in ridge:
		snow.append(point + Vector2(0, 0.191))
	_stroke(snow, 0.252, 0, 2.053, SNOW)
	for j in range(1, ridge.size()):
		var a: Vector2 = snow[j - 1]
		var b: Vector2 = snow[j]
		var count := ceili(a.distance_to(b) / 0.246)
		for k in count:
			var p := a.lerp(b, (k + 0.5) / count)
			_oval(p, 0.147, 0.133 + 0.036 * sin(7.9 * k), 1.016, 0.064 + k * 0.003, SNOW)
	# Chimney with a snow cap and contrasting bricks.
	_panel(0.66, 2.22, 0.343, 1.14, -0.302, 0.394, beam)
	for i in range(4):
		_panel(0.66, 2.224 + i * 0.135, 0.35, 0.014, -0.302, 0.401, OAK)
	_panel(0.66, 2.78, 0.428, 0.159, -0.302, 0.455, OAK)
	_panel(0.66, 2.886, 0.451, 0.103, -0.302, 0.47, SNOW)
	_panel(0.66, 2.937, 0.244, 0.015, -0.302, 0.276, Color("#473240"))

	for side in [-1, 1]:
		var x: float = side * 0.62
		_panel(side * 0.939, 0.82, 0.148, 1.64, 0.798, 0.16, OAK)
		_panel(side * 0.939, 0.82, 0.096, 1.64, 0.883, 0.043, beam)
		_stroke([Vector2(side * 0.977, 0.864), Vector2(side * 0.585, 1.254)], 0.129, 0.907, 0.086, OAK)
		_panel(x, 0.596, 0.496, 0.641, 0.861, 0.111, CREAM)
		_panel(x, 0.596, 0.421, 0.549, 0.924, 0.025, glass, true)
		_panel(x, 0.596, 0.043, 0.55, 0.941, 0.039, OAK)
		_panel(x, 0.624, 0.435, 0.043, 0.941, 0.039, OAK)
		_panel(x, 0.286, 0.58, 0.132, 0.908, 0.178, beam)
		_oval(Vector2(x, 0.36), 0.27, 0.055, 0.928, 0.15, SNOW)
		_panel(x * 0.699, 1.625, 0.214, 0.452, 0.833, 0.045, PINE)
		_panel(x * 0.699, 1.625, 0.156, 0.38, 0.868, 0.055, glass, true)

	_panel(0, 1.266, 1.968, 0.155, 0.888, 0.417, OAK)
	for i in range(9):
		_panel((i - 4) * 0.213, 1.449, 0.081, 0.322, 1.03, 0.088, beam)
	_panel(0, 1.617, 1.891, 0.085, 1.03, 0.142, OAK)
	_panel(0, 1.665, 1.884, 0.053, 1.03, 0.15, SNOW)
	for side in [-1, 1]:
		var wire := PackedVector2Array()
		for k in range(9):
			var t := k / 8.0
			var p := Vector2(side * 0.947 * t, 1.36 - 0.152 * sin(t * PI))
			wire.append(p)
			if k % 2 == 1:
				_oval(p - Vector2(0, 0.044), 0.044, 0.055, 1.136, 0.041, OAK if cleared else BULBS[k % 3], not cleared)
		_stroke(wire, 0.052, 1.104, 0.042, PINE)
	# Crossed skis on an enamel badge.
	var badge := Vector2(-0.08, 1.934)
	_oval(badge, 0.32, 0.32, 0.932, 0.201, GOLD)
	_oval(badge, 0.283, 0.283, 1.039, 0.025, PINE)
	for side in [-1, 1]:
		var tilt := Vector2(side * 0.21, 0.232)
		_stroke([badge - tilt, badge + tilt, badge + tilt + Vector2(side * 0.06, 0.024)], 0.082, 1.092 + side * 0.016, 0.043, CREAM)
	_oval(badge, 0.062, 0.062, 1.128, 0.042, BERRY)

func _bakery(wall: Color, glass: Color):
	# Curved display cases under a striped peppermint canopy.
	for side in [-1, 1]:
		var x: float = side * 0.653
		_oval(Vector2(x, 0.628), 0.296, 0.354, 0.867, 0.108, CREAM)
		_oval(Vector2(x, 0.628), 0.254, 0.307, 0.928, 0.027, glass, true)
		_panel(x, 0.437, 0.552, 0.058, 0.943, 0.115, OAK)
		for i in range(2):
			var p := Vector2(x + (i - 0.5) * 0.191, 0.522)
			_oval(p, 0.088, 0.076, 0.953, 0.08, Color("#a25443"))
			_oval(p + Vector2(0, 0.053), 0.094, 0.057, 0.964, 0.076, Color("#ff9fa5") if i else SNOW)
		_panel(0.958 * side, 0.65, 0.098, 1.3, 0.826, 0.105, CREAM)
		for i in range(5):
			var p := Vector2(0.958 * side, 0.135 + i * 0.204)
			_stroke([p - Vector2(0.027, 0.034), p + Vector2(0.027, 0.034)], 0.063, 0.878, 0.033, BERRY)
	_turn(0, 0, [Vector2(0, 1.25), Vector2(1.164, 1.25), Vector2(1.004, 1.544), Vector2(0, 1.544)], wall, 0.84)
	for i in range(11):
		var x := (i - 5) * 0.207
		var color := BERRY if i % 2 else CREAM
		_panel(x, 1.274, 0.207, 0.211, 0.906, 0.273, color)
		_oval(Vector2(x, 1.18), 0.103, 0.092, 1.031, 0.064, color)
	# The whole upper floor is a giant fluted cupcake, with three swirls of icing.
	_turn(0, 0, [Vector2(0.84, 1.366), Vector2(1.116, 2.026), Vector2(0, 2.026)], wall, 0.862, 36, 0.23)
	_turn(0, 0, [Vector2(0.897, 1.452), Vector2(0.94, 1.529)], GOLD, 0.875)
	_turn(0, 0, [Vector2(1.048, 1.961), Vector2(1.218, 2.018), Vector2(1.289, 2.164),
		Vector2(1.151, 2.328), Vector2(0, 2.35)], Color("#ff8bac"), 0.781)
	_turn(0, 0, [Vector2(1.097, 2.24), Vector2(1.183, 2.339), Vector2(1.12, 2.462),
		Vector2(0.822, 2.598), Vector2(0, 2.598)], SNOW, 0.794)
	_turn(-0.128, 0, [Vector2(0.777, 2.472), Vector2(0.848, 2.632), Vector2(0.611, 2.765),
		Vector2(0.338, 2.84), Vector2(0, 2.836)], Color("#fff0d3"), 0.83)
	for i in range(9):
		var angle := (i - 4) * 0.311
		var p := Vector2(sin(angle) * 1.148, 2.112 + 0.039 * sin(i * 4))
		_oval(p, 0.184, 0.154, cos(angle) * 0.919, 0.183, Color("#ff8bac"))
	for i in range(8):
		var angle := (i - 3.5) * 0.345
		var p := Vector2(sin(angle) * 1.17, 2.355)
		var run := Vector2(0.034, (-1 if i % 2 == 0 else 1) * 0.04)
		_stroke([p - run, p + run], 0.045, cos(angle) * 0.938, 0.109, [BERRY, GOLD, wall][i % 3])
	_turn(0.038, 0.123, [Vector2(0, 2.674), Vector2(0.178, 2.744), Vector2(0.253, 2.922),
		Vector2(0.215, 3.064), Vector2(0.119, 3.128), Vector2(0, 3.111)], BERRY)
	_oval(Vector2(-0.048, 3.024), 0.053, 0.049, 0.31, 0.051, CREAM)
	_stroke([Vector2(0.038, 3.074), Vector2(0.125, 3.258), Vector2(0.267, 3.334)], 0.065, 0.124, 0.062, PINE)
	_oval(Vector2(0, 3.183), 0.156, 0.068, 0.112, 0.058, Color("#60a452"))

func _observatory(wall: Color, glass: Color, cleared: bool):
	var navy := Color("#34316c")
	# Brass-capped stained glass bays and side roofs.
	for side in [-1, 1]:
		var x: float = side * 0.656
		_oval(Vector2(x, 0.927), 0.251, 0.242, 0.866, 0.141, GOLD)
		_panel(x, 0.596, 0.504, 0.628, 0.864, 0.139, GOLD)
		var arch := PackedVector2Array([Vector2(x - 0.198, 0.29), Vector2(x + 0.198, 0.29)])
		for i in 9:
			arch.append(Vector2(x, 0.917) + Vector2.from_angle(PI * i / 8) * 0.198)
		_shape(arch, 0.945, 0.033, glass, true)
		_panel(x, 0.715, 0.04, 0.776, 0.968, 0.04, navy)
		_panel(x, 0.713, 0.394, 0.045, 0.968, 0.04, navy)
		_star(Vector2(x, 0.713), 0.148, 1.02, navy)
		_star(Vector2(x, 0.713), 0.079, 1.058, GOLD)
		_panel(x, 0.258, 0.582, 0.127, 0.925, 0.168, navy)
		_panel(x, 1.2, 0.688, 0.105, 0.825, 0.186, navy)
		_turn(x, 0, [Vector2(0, 1.226), Vector2(0.656, 1.226), Vector2(0.559, 1.463),
			Vector2(0.252, 1.625), Vector2(0, 1.684)], navy, 1.416, 12, 0.124)
		_turn(x, 0, [Vector2(0.582, 1.387), Vector2(0.582, 1.481), Vector2(0.21, 1.761), Vector2(0, 1.782)], SNOW, 1.416, 12)
	_turn(0, 0, [Vector2(0.718, 1.243), Vector2(0.597, 2.272)], wall, 1.17, 12, 0.118)
	_turn(0, 0, [Vector2(0.807, 1.221), Vector2(0.795, 1.36)], GOLD, 1.185)
	# Layered clock face, brass studs and midnight hands.
	var dial := Vector2(0, 1.848)
	_oval(dial, 0.526, 0.526, 0.696, 0.322, navy)
	_oval(dial, 0.469, 0.469, 0.854, 0.087, GOLD)
	_oval(dial, 0.406, 0.406, 0.911, 0.068, glass, true)
	for i in 12:
		var p := dial + Vector2.from_angle(i * TAU / 12) * 0.343
		_oval(p, 0.024, 0.024, 0.958, 0.027, OAK if not cleared else GOLD)
	_stroke([dial + Vector2(-0.193, 0.116), dial, dial + Vector2(0.135, 0.252)], 0.053, 0.99, 0.041, navy if not cleared else CREAM)
	_oval(dial, 0.062, 0.062, 1.023, 0.044, BERRY)
	# Curving onion dome with an oversized star finial.
	_turn(0, 0, [Vector2(0.621, 2.239), Vector2(0.769, 2.331), Vector2(0.755, 2.417)], GOLD, 1.04)
	_turn(0, 0, [Vector2(0.683, 2.371), Vector2(0.865, 2.54), Vector2(0.83, 2.715),
		Vector2(0.538, 2.962), Vector2(0, 3.156)], navy, 0.977, 24, 0.215)
	for i in range(5):
		var angle := (i - 2) * 0.593
		_star(Vector2(0.846 * sin(angle), 2.625), 0.098, 0.85 * cos(angle), GOLD, not cleared)
	_turn(0, 0, [Vector2(0.699, 2.833), Vector2(0.724, 2.901), Vector2(0.401, 3.048), Vector2(0, 3.189)], SNOW)
	_star(Vector2(0, 3.193), 0.217, 0.172, GOLD, not cleared)

func _entry(door: Color, cleared: bool):
	for i in range(2):
		var r := 0.29 - i * 0.055
		var arch := PackedVector2Array([Vector2(-r, 0), Vector2(r, 0)])
		for j in range(13):
			arch.append(Vector2(0, 0.76) + Vector2.from_angle(j * PI / 12) * r)
		_shape(arch, 0.83 + i * 0.034, 0.065, CREAM if i == 0 else door)
	_panel(0, 0.244, 0.37, 0.304, 0.9, 0.022, door.lightened(0.13))
	_oval(Vector2(0.164, 0.467), 0.04, 0.04, 0.93, 0.061, GOLD)
	for i in range(12):
		var leaf := Vector2(0, 0.71) + Vector2.from_angle(i * TAU / 12) * 0.124
		_oval(leaf, 0.05, 0.05, 0.925, 0.04 + i * 0.001, PINE.lightened(0.17 * (i % 2)))
	for side in [-1, 1]:
		_oval(Vector2(0.05 * side, 0.59), 0.062, 0.04, 0.957, 0.034, BERRY)
	if cleared:
		_stroke([Vector2(-0.105, 0.738), Vector2(-0.02, 0.66), Vector2(0.125, 0.81)], 0.055, 0.99, 0.03, GOLD)

func sleigh(_game) -> Node3D:
	if models.has("sleigh"):
		return _finish("sleigh")
	_begin()
	var runner := [Vector2(-0.66, 0.076), Vector2(-0.56, 0.033), Vector2(0.43, 0.033),
		Vector2(0.552, 0.064), Vector2(0.637, 0.14), Vector2(0.673, 0.248),
		Vector2(0.649, 0.326), Vector2(0.584, 0.345), Vector2(0.548, 0.296)]
	var rail := [Vector2(-0.539, 0.643), Vector2(-0.457, 0.644), Vector2(-0.371, 0.547),
		Vector2(-0.28, 0.453), Vector2(-0.17, 0.406), Vector2(0.048, 0.38),
		Vector2(0.229, 0.39), Vector2(0.351, 0.464), Vector2(0.443, 0.571), Vector2(0.535, 0.584)]
	for side in [-1, 1]:
		_stroke(runner, 0.059, side * 0.237, 0.067, GOLD)
		for x in [-0.32, 0.32]:
			_stroke([Vector2(x * 1.149, 0.054), Vector2(x, 0.224)], 0.063, side * 0.237, 0.061, OAK)
		var hull := PackedVector2Array(rail)
		hull.append_array([Vector2(0.414, 0.221), Vector2(0.348, 0.176), Vector2(-0.389, 0.176)])
		_shape(hull, side * 0.259, 0.077, BERRY)
		_stroke(rail, 0.054, side * 0.259, 0.13, GOLD)
		_stroke([Vector2(-0.385, 0.23), Vector2(0.395, 0.23)], 0.028, side * 0.3, 0.022, GOLD)
		_oval(Vector2(-0.295, 0.358), 0.081, 0.081, side * 0.3, 0.029, GOLD)
		_oval(Vector2(-0.295, 0.358), 0.049, 0.049, side * 0.317, 0.012, PINE)
	_panel(0, 0.22, 0.801, 0.08, 0, 0.5, OAK)
	_panel(-0.167, 0.32, 0.471, 0.117, 0, 0.476, PINE)
	for x in [-0.435, 0.435]:
		var end := [Vector2(x * 0.84, 0.22), Vector2(x * 1.1, 0.58)]
		_stroke(end, 0.067, 0, 0.474, BERRY)
		_oval(end[1], 0.042, 0.042, 0, 0.552, GOLD)
	for i in range(2):
		var x := -0.25 + i * 0.135
		var z := -0.127 + i * 0.244
		var y := 0.626 - i * 0.107
		_panel(x, y - 0.125, 0.246, 0.25, z, 0.214, [Color("#56c3cc"), Color("#708c4e")][i])
		_panel(x, y - 0.12, 0.051, 0.263, z, 0.224, CREAM)
		_panel(x, y, 0.252, 0.017, z, 0.048, CREAM)
		for side in [-1, 1]:
			_oval(Vector2(x + side * 0.045, y + 0.034), 0.051, 0.028, z, 0.054, GOLD)
	return _finish("sleigh")
