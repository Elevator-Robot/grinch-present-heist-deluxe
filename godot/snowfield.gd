extends RefCounted
## Static scenery uses its own seed so the layout never affects heist rolls.
var rng := RandomNumberGenerator.new()
var trees := []
var patches := {}

func build(v):
    rng.seed = 2512
    for color in ["#185762", "#27726c", "#314c66"]:
        trees.append(_branches(Color(color)))
    var g = v.game
    g.box(v, Vector3.DOWN * 0.10, Vector3(54, 0.20, 46), "#98bbdf")
    var bounds: Rect2 = v.BOUNDS
    for trail in v.TRAILS:
        for i in range(1, trail.size()):
            _path(g, trail[i-1], trail[i], 48)
    for x in g.HOUSE_X:
        _path(g, Vector2(x, 280), Vector2(x, 447), 30)
    _path(g, Vector2(900, 455), Vector2(970, 570), 32)
    # Borders read as deep snowbanks, with a second row of forest beyond.
    for side in [-1, 1]:
        for vertical in [false, true]:
            var axis := Vector2.DOWN if vertical else Vector2.RIGHT
            var perp := Vector2(axis.y, axis.x)
            var length: float = axis.dot(bounds.size) * 0.5
            for j in range(-int(length), int(length)+90, 80):
                var point: Vector2 = bounds.get_center() + axis * j + perp * side * (perp.dot(bounds.size) * 0.5 + 58)
                g.ball(v, g.world_pos(point), 0.68, "#e4f1ff", Vector3(1.3, rng.randf_range(0.46, 0.87), 1.3))
                point += perp * side * rng.randf_range(70, 185)
                v.place(_tree(v, point, rng.randf_range(1.0, 2.1)), point)
    # Pocket groves on both sides of the trail. Leave intersections and the
    # full old playfield clear, including the routes in the resident AI.
    for i in 2:
        v.pines.append(fir(v, Vector2([65, 895][i], 300), 0.9, ""))
    for attempt in 470:
        var p := bounds.position + bounds.size * Vector2(rng.randf(), rng.randf())
        if Rect2(-65, -75, 1190, 1010).has_point(p) or not _open(v, p):
            continue
        fir(v, p, rng.randf_range(0.67, 1.37))
    _holly(v)
    var tree := fir(v, v.STAR_TREE, 1.45)
    for j in 42:
        var a := j * 2.4
        var y := 0.52 + j * 0.033
        var radius := 0.63 - (y - 0.4) * 0.27
        g.ball(tree, Vector3(cos(a)*radius, y, sin(a)*radius), 0.056, ["#ff5255","#ffce43","#62ffcc"][j%3])
    for i in 4:
        var ray = g.ball(tree, Vector3(0, 2.14, 0), 0.18, "#ffbf37", Vector3(0.25, 1.25, 0.32))
        ray.rotation.z = i * PI / 4
    _pavers(v)
    # Powder flecks, soft depressions and packed paths in the ground mesh.
    for i in 2200:
        var pt := bounds.position + bounds.size * Vector2(rng.randf(), rng.randf())
        _patch(g.world_pos(pt), rng.randf_range(0.009, 0.042), Color("#f2fbff"), 0.013)
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.vertex_color_is_srgb = true
    # Small chunks let the camera cull the paths outside its view.
    for surface in patches.values():
        var mesh := MeshInstance3D.new()
        surface.set_material(material)
        surface.index()
        mesh.mesh = surface.commit()
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        v.add_child(mesh)
    patches.clear()

# Bright berry clusters mark the two sides of the southern loop.
func _holly(v):
    var g = v.game
    var path = v.TRAILS[2]
    for i in range(2, path.size() - 1):
        var a: Vector2 = path[i-1]
        var b: Vector2 = path[i]
        for side in [-1, 1]:
            for fraction in [0.24, 0.65]:
                var point: Vector2 = a.lerp(b, fraction) + a.direction_to(b).orthogonal() * side * 91
                if v.blocked(point):
                    continue
                var shrub: Node3D = v.place(Node3D.new(), point, Vector2(56, 36), 0, "holly")
                for j in [-1, 0, 1]:
                    var at := Vector3(j * 0.19, 0.13 if j else 0.23, 0)
                    g.ball(shrub, at, 0.20, "#157365" if j else "#105361")
                    g.ball(shrub, at + Vector3.UP*0.12, 0.19, "#deeeff", Vector3(1,0.65,1))
                    g.ball(shrub, at + Vector3(0,0.07,0.185), 0.061, "#fa2446")
                    g.ball(shrub, at + Vector3(0.08,0.12,0.15), 0.045, "#fe4f51")

func _open(v, p: Vector2) -> bool:
    if p.distance_to(v.MILL) < 240 or p.distance_to(v.STAR_TREE) < 245 or Rect2(-1080, 100, 675, 375).has_point(p):
        return false
    for rect in v.solids:
        if rect.grow(90).has_point(p):
            return false
    for trail in v.TRAILS:
        for i in range(1, trail.size()):
            if Geometry2D.get_closest_point_to_segment(p, trail[i-1], trail[i]).distance_to(p) < 125:
                return false
    return true

func _tree(v, p: Vector2, s: float) -> MeshInstance3D:
    var tree := MeshInstance3D.new()
    tree.mesh = trees[rng.randi_range(0, 2)]
    tree.rotation.y = rng.randf() * TAU
    tree.scale = Vector3.ONE * s
    _patch(v.game.world_pos(p), 0.62*s, Color("#80a3cf"), 0.008)
    return tree

func fir(v, p: Vector2, s: float, trick := "pine") -> Node3D:
    return v.place(_tree(v, p, s), p, Vector2.ONE * 24 * s, 190*s, trick)

# Worn stone pavers just breaking through the snow along the shopping street.
# Their perimeter and top use the same culling chunks as the packed trails.
func _pavers(v):
    var colors := [Color("#8399bd"), Color("#98abc9"), Color("#a7b5d4"), Color("#939ac0")]
    for i in range(1, v.TRAILS[0].size()):
        var a: Vector2 = v.TRAILS[0][i-1]
        var b: Vector2 = v.TRAILS[0][i]
        var count := roundi(a.distance_to(b)/40.0)
        var angle := a.angle_to_point(b)
        for row in range(-2, 3):
            for j in count:
                if rng.randf() < 0.16 + 0.09 * absf(row):
                    continue
                var point := a.lerp(b, (j + 0.5 + 0.35 * (row%2)) / count)
                var offset := Vector2(0, row * 18.0).rotated(angle)
                var center: Vector3 = v.game.world_pos(point + offset)
                var surface := _chunk(center)
                var color: Color = colors[rng.randi_range(0, 3)]
                var rim := PackedVector3Array()
                var size := Vector2(rng.randf_range(0.13,0.19), rng.randf_range(0.06,0.085))
                var tilt := angle + rng.randf_range(-0.08,0.08)
                for corner in [Vector2(-0.8,-1), Vector2(0.77,-1), Vector2(1,-0.56), Vector2(1,0.75),
                        Vector2(0.72,1), Vector2(-0.9,1), Vector2(-1,0.7), Vector2(-1,-0.58)]:
                    var p: Vector2 = (corner * size).rotated(tilt)
                    rim.append(Vector3(p.x,0.019,p.y))
                surface.set_color(color)
                surface.set_normal(Vector3.UP)
                for k in rim.size():
                    surface.add_vertex(center + rim[k-1])
                    surface.add_vertex(center + rim[k])
                    surface.add_vertex(center + Vector3.UP*0.026)

func _path(g, start: Vector2, end: Vector2, width: float):
    var count := ceili(start.distance_to(end)/16)
    for i in count+1:
        var center := start.lerp(end, float(i)/count)
        var r := width * rng.randf_range(0.93, 1.13)
        _patch(g.world_pos(center), (r+7)/100, Color("#88acce"), 0.003)
        _patch(g.world_pos(center), r/100, Color("#bcd6ed"), 0.006)
        var drift := start.direction_to(end).orthogonal() * rng.randf_range(-r, r)
        _patch(g.world_pos(center+drift), 0.057, Color("#accbe8"), 0.010)

func _chunk(p: Vector3) -> SurfaceTool:
    var key := Vector2i(floori(p.x / 4), floori(p.z / 4))
    if not patches.has(key):
        patches[key] = SurfaceTool.new()
        patches[key].begin(Mesh.PRIMITIVE_TRIANGLES)
    return patches[key]

func _patch(p: Vector3, radius: float, color: Color, y: float):
    var paint := _chunk(p)
    paint.set_normal(Vector3.UP)
    paint.set_color(color)
    p.y = y
    for i in 8:
        paint.add_vertex(p)
        for j in [i, i+1]:
            var angle: float = j * PI * 0.25
            paint.add_vertex(p + Vector3(cos(angle), 0, sin(angle)) * radius)

# Alternating lobes and a turned-under rim give each bough a soft cap of snow.
func _branches(green: Color) -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.vertex_color_is_srgb = true
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    st.set_material(material)
    st.set_smooth_group(-1)
    for level in range(-1, 3):
        var r := 0.63 - level * 0.115
        var h := 0.44 + level * 0.47
        var layers := [[0,0.18], [1,0.03], [0.96,0.12], [0.88,0.19], [0.36,0.68], [0,0.82]]
        if level == -1:
            layers = [[0.16,0.03], [0.16,0.62]]
        var lower := PackedVector3Array()
        for row in layers.size():
            var ring := PackedVector3Array()
            for i in 16:
                var a := TAU * i / 16 + level * 0.5
                var scallop := float(i % 2) if level >= 0 and row in [1,2,3] else 0.0
                var radius: float = r * layers[row][0] * (1.0 - scallop*0.14)
                ring.append(Vector3(cos(a) * radius, h + layers[row][1] + scallop*0.081, sin(a) * radius))
            if row > 0:
                st.set_color(Color("#734455") if level < 0 else (Color("#dce9ff") if row >= 4 else green.lightened(level * 0.08)))
                for i in 16:
                    var j := (i+1)%16
                    for pt in [lower[i], lower[j], ring[i], ring[i], lower[j], ring[j]]:
                        st.add_vertex(pt)
            lower = ring
    st.generate_normals()
    return st.commit()
