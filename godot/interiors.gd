extends RefCounted

# All positions are in the original room coordinates. The stage applies the
# bedroom scale once, including the floor, door mats and interactive props.
const WOOD = "#673744"
const CREAM = "#ffebbe"
const GOLD = "#ffc259"
const BERRY = "#c33750"
const TEAL = "#338e89"
const PLUM = "#9d6197"
const TREE_BASE = Vector2(126, 250)

var g
var stage: Node3D
var upholstery := {}
var branches: Node3D
var faded := false

func build(game):
    g = game
    stage = g.stage3d
    branches = null
    faded = false
    _shell()
    if g.area == 0:
        _living_room()
    else:
        _bedroom(g.area == 1)

func _prop(title: String, point: Vector2) -> Node3D:
    var root := Node3D.new()
    root.name = title
    root.position = g.world_pos(point)
    stage.add_child(root)
    return root

# Move the interior vertices of a subdivided cube to the bevel lines. Shared
# normals across the six faces give upholstery a rounded, stitched profile.
func _padded(parent, center, size: Vector3, color):
    if not upholstery.has(size):
        var source := BoxMesh.new()
        source.subdivide_width = 2
        source.subdivide_depth = 2
        source.subdivide_height = 2
        var arrays := source.surface_get_arrays(0)
        var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
        var radius := minf(0.115, size[size.min_axis_index()] * 0.45)
        var core := size * 0.5 - Vector3.ONE * radius
        for i in points.size():
            var corner := points[i].sign() * core
            normals[i] = points[i].round().normalized()
            points[i] = corner + normals[i] * radius
        arrays[Mesh.ARRAY_VERTEX] = points
        arrays[Mesh.ARRAY_NORMAL] = normals
        var mesh := ArrayMesh.new()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
        upholstery[size] = mesh
    var item = g.box(parent, center, size, color)
    item.mesh = upholstery[size]
    return item

func _shell():
    var wall = ["#40817b", "#b24e60", "#535a87"][g.room] if g.area == 0 else [TEAL, PLUM][g.area - 1]
    # A cutaway dollhouse on a dark plinth, with an opening at the return mat.
    g.box(stage, Vector3(0, -0.40, 0), Vector3(24, 0.1, 24), "#21223c")
    g.box(stage, Vector3(0, -0.17, 0.30), Vector3(9.60, 0.29, 5.10), WOOD)
    var pine = ["#d39361", "#dd9d68", "#d79764", "#dba16e", "#ce8f5c"]
    for i in 17:
        var z := -2.10 + i * 0.3
        g.box(stage, Vector3(0, -0.025, z), Vector3(9.60, 0.05, 0.292), pine[i % pine.size()])
        for x in [-3.8, -0.8, 2.2]:
            g.box(stage, Vector3(x + (i % 3) * 0.95, 0.001, z), Vector3(0.012, 0.004, 0.30), "#b37453")
    g.box(stage, Vector3(0, 0.78, -2.30), Vector3(9.60, 1.56, 0.16), wall)
    for y in [0.09, 1.56]:
        g.box(stage, Vector3(0, y, -2.22), Vector3(9.6, 0.16, 0.20), WOOD)
        g.box(stage, Vector3(0, y, -2.11), Vector3(9.63, 0.04, 0.04), "#df9e64")
    for side in [-1, 1]:
        g.box(stage, Vector3(side * 4.71, 0.20, 0.3), Vector3(0.18, 0.44, 5.1), WOOD)
        g.box(stage, Vector3(side * 2.76, 0.06, 2.77), Vector3(3.99, 0.14, 0.16), WOOD)
        g.box(stage, Vector3(side * 4.71, 0.80, -2.18), Vector3(0.20, 1.60, 0.20), WOOD)
        _window(side * 3.60)
    # Chunky timber framing and illuminated boughs above the doors.
    for x in [-2.58, 2.58] if g.area else [-2.58, -0.45, 1.64]:
        _padded(stage, Vector3(x, 0.81, -2.14), Vector3(0.16,1.62,0.17), WOOD)
        for side in [-1,1]:
            var brace = _padded(stage, Vector3(x+side*0.22,1.31,-2.14), Vector3(0.65,0.11,0.11), WOOD)
            brace.rotation.z = side * 0.76
        g.ball(stage, Vector3(x,1.09,-2.045), 0.047, GOLD)
    for i in 45:
        var x := (i-22)*0.21
        var y := 1.67 - 0.13 * absf(sin(i*PI/11))
        g.ball(stage, Vector3(x, y, -2.08), 0.114, "#26584c", Vector3(1.33,0.84,0.86))
        if i % 2 == 0:
            var tint = [BERRY, GOLD, CREAM][(i+g.room)%3]
            g.ball(stage, Vector3(x, y-0.068, -1.98), 0.06, tint)
    var mat := _prop("ExitMat", Vector2(480, 535))
    _padded(mat, Vector3(0, 0.01, 0), Vector3(1.5, 0.02, 0.90), BERRY)
    for side in [-1, 1]:
        g.box(mat, Vector3(side * 0.61, 0.022, 0), Vector3(0.04, 0.006, 0.9), GOLD)
        g.box(mat, Vector3(side * 0.12, 0.023, 0.08), Vector3(0.36, 0.008, 0.09), CREAM).rotation.y = side * 0.64

func _window(x):
    var frame := _prop("Window", Vector2(480 + x * 100, 78))
    g.box(frame, Vector3(0, 0.85, 0.04), Vector3(1.45, 1.04, 0.10), CREAM)
    g.box(frame, Vector3(0, 0.85, 0.10), Vector3(1.31, 0.91, 0.03), "#314f85")
    if x < 0:
        g.ball(frame, Vector3(0.31, 1.09, 0.12), 0.145, "#ffefc9", Vector3(1, 1, 0.12))
    for i in 3:
        var fir = g.cone(frame, Vector3(-0.34+i*0.34, 0.57, 0.125), 0.21, 0.54 if i else 0.77, "#1b3551")
        fir.scale.z = 0.06
    for i in 6:
        g.ball(frame, Vector3(-0.5 + 0.19 * i, 0.5 + (i * 3 % 5) * 0.13, 0.13), 0.027, "#aacded")
    g.box(frame, Vector3(0, 0.85, 0.14), Vector3(1.36, 0.05, 0.06), CREAM)
    g.box(frame, Vector3(0, 0.85, 0.14), Vector3(0.05, 1.00, 0.06), CREAM)
    g.box(frame, Vector3(0, 0.35, 0.13), Vector3(1.59, 0.09, 0.20), WOOD)
    for side in [-1, 1]:
        _padded(frame, Vector3(0.68 * side, 0.96, 0.16), Vector3(0.28, 1.03, 0.15), BERRY).rotation.z = side * 0.14
        g.box(frame, Vector3(0.71 * side, 0.73, 0.24), Vector3(0.28, 0.07, 0.05), GOLD)

func _rug(accent):
    var rug := _prop("Rug", Vector2(480, 327))
    _padded(rug, Vector3(0, 0.009, 0), Vector3(4.28, 0.018, 2.36), WOOD)
    _padded(rug, Vector3(0, 0.020, 0), Vector3(4.17, 0.01, 2.25), accent)
    for side in [-1, 1]:
        for z in [0.79, 1.06]:
            g.box(rug, Vector3(0, 0.027, side * z), Vector3(4.12, 0.005, 0.028), GOLD)
        for i in range(-5, 6):
            g.box(rug, Vector3(i * 0.37, 0.028, side * 0.925), Vector3(0.125, 0.005, 0.125), CREAM).rotation.y = PI / 4
        for i in range(-4, 5):
            g.box(rug, Vector3(side * 2.20, 0.01, i * 0.25), Vector3(0.12, 0.015, 0.06), "#efc58d")

func _door(kids: bool):
    var door := _prop("KidsDoor" if kids else "MasterDoor", Vector2(360 if kids else 720, 110))
    var paint := TEAL if kids else PLUM
    g.box(door, Vector3(0, 0.72, -0.26), Vector3(1.00, 1.44, 0.17), WOOD)
    g.box(door, Vector3(0, 0.66, -0.16), Vector3(0.82, 1.32, 0.05), paint)
    for y in [0.29, 0.96]:
        _padded(door, Vector3(0, y, -0.12), Vector3(0.66, 0.44, 0.075), "#5cacac" if kids else "#c381af")
    g.box(door, Vector3(0, 0.96, -0.06), Vector3(0.18, 0.18, 0.03), CREAM).rotation.z = PI / 4
    g.ball(door, Vector3(0.30, 0.61, -0.065), 0.064, GOLD)
    g.box(door, Vector3(0, 0.012, 0.14), Vector3(1.04, 0.024, 0.56), paint)

func _hearth():
    var hearth := _prop("Hearth", Vector2(540, 78))
    g.box(hearth, Vector3(0, 0.46, 0.03), Vector3(1.56, 0.92, 0.12), "#9b4b40")
    g.box(hearth, Vector3(0, 0.42, 0.10), Vector3(1.14, 0.71, 0.035), "#482537")
    _padded(hearth, Vector3(0, 0.94, 0.10), Vector3(1.81, 0.13, 0.27), WOOD)
    for i in range(-2, 3):
        var height := 0.50 - absf(i) * 0.095
        g.cone(hearth, Vector3(i * 0.19, 0.17 + height * 0.5, 0.15), 0.16, height, "#ff782a").rotation.z = -i * 0.14
        g.ball(hearth, Vector3(i * 0.19, 0.23, 0.19), 0.11, GOLD, Vector3(1, 1.48, 0.55))
    var ember := OmniLight3D.new()
    ember.light_color = Color("#ffab55")
    ember.light_energy = 1.55
    ember.omni_range = 2.3
    ember.position = Vector3(0, 0.5, 0.5)
    hearth.add_child(ember)
    for side in [-1, 1]:
        _padded(hearth, Vector3(side * 0.54, 0.79, 0.26), Vector3(0.15, 0.32, 0.08), BERRY)
        _padded(hearth, Vector3(side * 0.59, 0.66, 0.26), Vector3(0.25, 0.13, 0.09), BERRY)
        g.box(hearth, Vector3(side * 0.54, 0.94, 0.26), Vector3(0.19, 0.09, 0.10), CREAM)

func _living_room():
    _door(true)
    _door(false)
    _hearth()
    _rug([BERRY, "#417e84", "#744272"][g.room])
    var sofa := _prop("Sofa", Vector2(480, 320))
    _padded(sofa, Vector3(0, 0.19, 0), Vector3(2.40, 0.29, 0.50), "#28605d")
    _padded(sofa, Vector3(0, 0.43, -0.16), Vector3(2.30, 0.41, 0.18), "#458673")
    for side in [-1, 1]:
        _padded(sofa, Vector3(side * 1.085, 0.37, 0), Vector3(0.23, 0.27, 0.49), "#52947d")
    for i in range(-1, 2):
        var loose = g.couch_messed[g.room]
        var pos := Vector3(i * 0.64, 0.365, 0.065)
        if loose:
            pos = Vector3(i * 0.76, 0.12, 0.53 + 0.20 * i)
        var cushion = _padded(sofa, pos, Vector3(0.62, 0.17, 0.37), "#88c29d")
        if loose:
            cushion.rotation.y = 0.8 + i * 1.2
    var table := _prop("Table", Vector2(145, 395))
    var flipped = g.table_flipped[g.room]
    _padded(table, Vector3(0, 0.06 if flipped else 0.39, 0), Vector3(1.20, 0.12, 0.30), "#8c4737")
    for x in [-0.49, 0.49]:
        for z in [-0.085, 0.085]:
            g.box(table, Vector3(x, 0.28 if flipped else 0.17, z), Vector3(0.095, 0.34, 0.095), WOOD)
    _tree()
    for gift in g.gifts:
        if gift.room == g.room and not gift.taken:
            _present(gift)

func _present(gift):
    var parcel := _prop("Gift%d" % gift.kind, gift.pos)
    var color = ["#fa4056", "#2598ad", "#ef9c2f"][gift.kind - 1]
    _padded(parcel, Vector3(0, 0.14, 0), Vector3(0.34, 0.28, 0.34), color)
    _padded(parcel, Vector3(0, 0.30, 0), Vector3(0.38, 0.075, 0.38), color)
    g.box(parcel, Vector3(0, 0.17, 0), Vector3(0.07, 0.35, 0.385), CREAM)
    g.box(parcel, Vector3(0, 0.17, 0), Vector3(0.385, 0.35, 0.07), CREAM)
    for side in [-1, 1]:
        g.ball(parcel, Vector3(side * 0.073, 0.38, 0), 0.057, CREAM, Vector3(1.6, 0.76, 0.74)).rotation.z = side * 0.49

func _tree():
    var tree := _prop("Tree", TREE_BASE)
    _padded(tree, Vector3(0, 0.13, 0), Vector3(0.40, 0.26, 0.30), WOOD)
    branches = Node3D.new()
    tree.add_child(branches)
    var trashed = g.tree_messed[g.room]
    if trashed:
        branches.rotation.z = -0.18
    var candy = [BERRY, GOLD, ["#ff88a2", "#54dbea", "#d79bfa"][g.room]]
    for tier in 3:
        var radius := 0.51 - tier * 0.105
        var y := 0.26 + tier * 0.35
        g.cone(branches, Vector3(0, y + 0.31, 0), radius, 0.65, ["#165847", "#247358", "#489867"][tier])
        for i in 6:
            var angle := i * TAU / 6 + tier * 0.5
            var pos := Vector3(cos(angle) * radius, y + 0.075, sin(angle) * radius)
            if not trashed:
                g.ball(branches, pos * Vector3(0.92, 1, 0.92), 0.065, candy[(i + tier) % 3])
            elif tier == 0:
                g.ball(tree, Vector3(i * 0.32 - 0.80, 0.055, 0.60 + 0.15 * sin(i * 4)), 0.055, candy[i % 3])
    for i in 4:
        g.ball(branches, Vector3(0, 1.60, 0), 0.16, GOLD, Vector3(0.29, 1, 0.36)).rotation.z = PI * i / 4

# The tree is tall enough to conceal an entire character on its far side.
# Fade just the canopy, leaving both the solid base and the gifts readable.
func update_visibility(game):
    if not is_instance_valid(branches):
        return
    var behind := Rect2(TREE_BASE - Vector2(62, 160), Vector2(124, 160))
    var overlap := behind.has_point(game.player)
    for guard in game.guards:
        if guard.room == game.room and guard.area == game.area and behind.has_point(guard.pos):
            overlap = true
    if overlap == faded:
        return
    faded = overlap
    for part in branches.get_children():
        var material: StandardMaterial3D = part.material_override.duplicate()
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if faded else BaseMaterial3D.TRANSPARENCY_DISABLED
        material.albedo_color.a = 0.21 if faded else 1.0
        part.material_override = material

func _bedroom(kids: bool):
    var accent := TEAL if kids else PLUM
    _rug(accent)
    _window(0)
    var bed := _prop("Bed", Vector2(193, 280))
    _padded(bed, Vector3(0, 0.15, 0), Vector3(1.90, 0.30, 1.40), WOOD)
    _padded(bed, Vector3(0, 0.35, 0), Vector3(1.80, 0.15, 1.30), CREAM)
    _padded(bed, Vector3(0, 0.42, -0.62), Vector3(1.88, 0.42, 0.16), WOOD)
    var messy = g.bed_messed[g.room][g.area - 1]
    for side in [-1, 1]:
        var pillow = _padded(bed, Vector3(side * 0.405, 0.49, -0.37), Vector3(0.74, 0.19, 0.35), "#fff9e7")
        if messy:
            pillow.position.z += 0.17
            pillow.rotation.y = side * 0.53
    var quilt := Node3D.new()
    bed.add_child(quilt)
    quilt.position = Vector3(0, 0.45, 0.22)
    if messy:
        quilt.position += Vector3(0.15, 0.04, 0.26)
        quilt.rotation.y = 0.30
    _padded(quilt, Vector3.ZERO, Vector3(1.82, 0.20, 0.90), accent)
    _padded(quilt, Vector3(0, 0.07, -0.29), Vector3(1.84, 0.15, 0.21), "#89d4cb" if kids else "#db9fca")
    for i in range(-2, 3):
        g.box(quilt, Vector3(i * 0.31, 0.1, 0.11), Vector3(0.13, 0.01, 0.13), CREAM).rotation.y = PI / 4
    var dresser := _prop("Dresser", Vector2(800, 267.5))
    var opened = g.kid_dresser_messed[g.room] if kids else g.bedroom_messed[g.room][1]
    g.box(dresser, Vector3(0, 0.31, -0.05), Vector3(1.34, 0.62, 0.65), WOOD)
    _padded(dresser, Vector3(0, 0.65, 0), Vector3(1.40, 0.09, 0.75), "#a65841")
    for i in 3:
        var z := 0.30 + (0.08 * i if opened else 0.0)
        _padded(dresser, Vector3(0, 0.13 + i * 0.19, z - 0.045), Vector3(1.19, 0.17, 0.23), "#e6995b")
        for side in [-1, 1]:
            g.ball(dresser, Vector3(side * 0.36, 0.13 + i * 0.19, z + 0.08), 0.044, GOLD)
    if kids:
        for i in 4:
            var p := Vector2(650 + 30 * i, 420 + i % 2 * 10)
            if g.bedroom_messed[g.room][0]:
                p = Vector2(590 + 58 * i, 474 - i % 2 * 68)
            var block = _padded(stage, g.world_pos(p) + Vector3.UP * 0.115, Vector3.ONE * 0.23, [BERRY, GOLD, TEAL, PLUM][i])
            block.rotation.y = 1.48 * i
