extends RefCounted
## The closed shops sell their wares with giant rooftop signs. No doors to
## confuse with the three playable houses. Batch painted wood and lit glass.

const OAK = Color("#583345")
const PINE = Color("#1b685c")
const BERRY = Color("#cc3449")
const SNOW = Color("#c0d9ee")
const CREAM = Color("#ffda95")
const GOLD = Color("#ffb53e")
const GLASS = Color("#ffcf69")
const WALLS = [Color("#bc5452"), Color("#467b99"), Color("#d88944"), Color("#378580"),
    Color("#ab5483"), Color("#447367"), Color("#975331"), Color("#685291")]
const TRIM = [Color("#256064"), Color("#873957"), Color("#3a587f"), Color("#663455"),
    Color("#304470"), Color("#b34746"), Color("#48876e"), Color("#bd503d")]

var models := {}
var units := {}
var timber := SurfaceTool.new()
var lamps := SurfaceTool.new()
var wall: Color
var accent: Color
var variant: int

func shop(index: int) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    var key := posmod(index, 32)
    if not models.has(key):
        var shape := key % 8
        variant = key / 8
        wall = WALLS[(key + variant * 3) % 8]
        accent = TRIM[(key + variant * 3) % 8]
        for surface in [timber, lamps]:
            surface.begin(Mesh.PRIMITIVE_TRIANGLES)
            var mat := StandardMaterial3D.new()
            mat.vertex_color_use_as_albedo = true
            mat.vertex_color_is_srgb = true
            if surface == lamps:
                mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            surface.set_material(mat)
        _storefront(shape)
        match shape:
            0: _cocoa()
            1: _alchemist()
            2: _gingerbread()
            3: _hatter()
            4: _candles()
            5: _bookshop()
            6: _toys()
            7: _post()
        var mesh := ArrayMesh.new()
        for surface in [timber, lamps]:
            surface.index()
            surface.commit(mesh)
        models[key] = mesh
    item.mesh = models[key]
    return item

# Cache the unit geometry. Most of the smaller ornaments only occupy a few
# pixels on screen, so keep their radial subdivision modest.
enum { BOX, DROP, DISC, CAP }
func _part(kind: int, p: Vector3, size: Vector3, color: Color, angle := 0.0):
    if not units.has(kind):
        var source: PrimitiveMesh
        if kind == BOX:
            source = BoxMesh.new()
        elif kind == DROP:
            var sphere := SphereMesh.new()
            sphere.radial_segments = 8
            sphere.rings = 3
            source = sphere
        else:
            var tube := CylinderMesh.new()
            tube.radial_segments = 12
            tube.top_radius = 0.04 if kind == CAP else 0.5
            tube.height = 1.0
            source = tube
        units[kind] = source.surface_get_arrays(0)
    var arrays: Array = units[kind]
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
    var spin := Basis(Vector3.BACK, angle)
    var out := lamps if color == GLASS else timber
    out.set_color(color)
    for i in arrays[Mesh.ARRAY_INDEX]:
        out.set_normal(spin * (normals[i] / size).normalized())
        out.add_vertex(p + spin * (size * vertices[i]))

func _plank(x: float, y: float, z: float, w: float, h: float, d: float, color: Color, angle := 0.0):
    _part(BOX, Vector3(x, y, z), Vector3(w, h, d), color, angle)

func _drop(x: float, y: float, z: float, w: float, h: float, d: float, color: Color, angle := 0.0):
    _part(DROP, Vector3(x, y, z), Vector3(w, h, d), color, angle)

func _storefront(shape: int):
    _plank(0, 0.65, 0, 2, 1.30, 1.50, wall)
    _plank(0, 0.11, 0, 2.01, 0.22, 1.51, accent)
    _plank(0, 1.24, 0, 2.11, 0.18, 1.56, OAK)
    _plank(0, 1.14, 0, 2.04, 0.055, 1.55, CREAM)
    for side in [-1, 1]:
        # Timber posts, upstairs brackets and side lights wrap the corners.
        _plank(side * 0.92, 0.67, 0, 0.14, 1.07, 1.56, OAK)
        if shape in [2, 4, 6]:
            _plank(side * 0.77, 1.004, 0.78, 0.41, 0.09, 0.08, CREAM, side * 0.79)
        elif shape in [0, 1, 5]:
            _plank(side * 0.92, 0.66, 0.784, 0.09, 1.02, 0.061, CREAM)
            for h in [0.2, 0.97]:
                _plank(side * 0.92, h, 0.784, 0.17, 0.086, 0.074, GOLD)
        else:
            for i in 5:
                _plank(side * 0.92, 0.21+i*0.19, 0.786, 0.14, 0.071, 0.061, CREAM, 0.38)
        _plank(side * 1.01, 0.72, 0, 0.05, 0.64, 0.83, accent)
        _plank(side * 1.03, 0.72, 0, 0.02, 0.49, 0.71, GLASS)
        _plank(side * 1.05, 0.72, 0, 0.02, 0.52, 0.06, OAK)
        _plank(side * 1.05, 0.72, 0, 0.02, 0.06, 0.73, OAK)
        _plank(side * 0.55, 0.71, -0.76, 0.44, 0.49, 0.04, GLASS)
        _plank(side * 0.55, 0.71, -0.79, 0.045, 0.52, 0.04, OAK)
    if shape in [1, 6]:
        for s in [-1, 1]:
            _drop(s*0.411, 0.69, 0.75, 0.756, 0.86, 0.12, accent)
            _drop(s*0.411, 0.69, 0.78, 0.636, 0.74, 0.12, GLASS)
            for j in 4:
                _plank(s*0.411, 0.69, 0.839, 0.65, 0.052, 0.021, OAK, j*PI/4)
        return
    var bays := 1 + (shape + variant) % 3
    for i in bays:
        var w := 1.55 / bays
        var x := -0.775 + w * (i + 0.5)
        _plank(x, 0.68, 0.77, w-0.02, 0.78, 0.08, accent)
        _plank(x, 0.68, 0.813, w-0.13, 0.61, 0.01, GLASS)
        _plank(x, 0.78, 0.826, w-0.12, 0.049, 0.035, OAK)
        for j in range(1, 5-bays):
            _plank(x + (j / (5.0-bays) - 0.5) * (w-0.12), 0.68, 0.826, 0.044, 0.63, 0.035, OAK)
    _plank(0, 0.283, 0.79, 1.68, 0.09, 0.12, CREAM)
    if shape == 5:
        for j in 12:
            var height := 0.175 + 0.061 * sin(4.2*j)
            _plank((j-5.5)*0.117, 0.33+height*0.5, 0.839, 0.108, height, 0.021, [PINE, BERRY, accent, OAK][j%4])
    elif shape in [0, 3, 4]:
        for j in 5:
            var x := 0.286*(j-2)
            _plank(x, 0.413, 0.836, 0.167, 0.15, 0.022, wall if j%2 else accent)
            _drop(x, 0.51, 0.834, 0.175, 0.079, 0.032, CREAM)
    else:
        for j in 8:
            _plank((j-3.5)*0.204, 0.129, 0.776, 0.112, 0.112, 0.063, GOLD, PI/4)
    if (shape + variant) % 2:
        for i in 9:
            var x := (i-4) * 0.176
            _plank(x, 1.048, 0.791, 0.176, 0.17, 0.11, CREAM if i % 2 else accent)
            _drop(x, 0.968, 0.792, 0.177, 0.13, 0.11, CREAM if i % 2 else accent)

func _cornice(y: float):
    _plank(0, y, 0, 2.12, 0.18, 1.61, accent)
    _plank(0, y+0.13, 0, 2.16, 0.11, 1.65, SNOW)
    for i in 8:
        _drop((i-3.5)*0.261, y+0.113, 0.74, 0.34, 0.20 + sin(i*7)*0.075, 0.22, SNOW)

func _cocoa():
    _cornice(1.35)
    var mug: Color = [BERRY, PINE, accent, wall][variant]
    _part(DISC, Vector3(-0.12, 1.57, 0), Vector3(1.56, 0.10, 1.32), CREAM)
    for i in 10:
        var a := i * TAU / 10
        _plank(0.53+0.305*cos(a), 1.99+0.254*sin(a), 0, 0.14, 0.236, 0.16, mug, a)
    _part(DISC, Vector3(-0.14, 2, 0), Vector3(1.06, 0.77, 1.05), mug)
    for h in [1.68, 2.31]:
        _part(DISC, Vector3(-0.14, h, 0), Vector3(1.11, 0.078, 1.11), CREAM)
    for i in 3:
        _plank(-0.14, 2, 0.54, 0.08, 0.42, 0.06, CREAM, i*PI/3)
        _drop(-0.14+0.066*i, 2.4+0.14*i, 0, 1.09-0.28*i, 0.37, 1.01-0.26*i, SNOW)
    _drop(0.055, 2.93, 0.08, 0.221, 0.24, 0.22, BERRY)
    _plank(-0.46, 2.64, 0, 0.139, 0.67, 0.13, OAK, 0.31)

func _alchemist():
    _cornice(1.32)
    _part(DISC, Vector3(0, 1.95, 0), Vector3(1.62, 0.94, 1.43), wall)
    for i in 8:
        var a := i * PI/4
        _drop(0.78*sin(a), 1.93, 0.69*cos(a), 0.30, 0.55, 0.25, GLASS)
    for y in [1.59, 2.31]:
        _part(DISC, Vector3(0, y, 0), Vector3(1.76, 0.10, 1.51), GOLD)
    _part(CAP, Vector3(0, 2.89, 0), Vector3(2.11, 1.12, 1.64), accent)
    _part(CAP, Vector3(0, 3.01, 0), Vector3(1.83, 0.99, 1.45), SNOW)
    _drop(0, 3.55, 0, 0.22, 0.25, 0.22, GOLD)
    if variant % 2:
        _part(DISC, Vector3(0, 2.79, 0), Vector3(1.35, 0.122, 1.12), accent)
        _part(DISC, Vector3(0, 2.89, 0), Vector3(1.28, 0.093, 1.08), SNOW)

func _gingerbread():
    # A caramel gambrel roof, iced along its bent edges.
    _plank(0, 1.61, 0, 1.59, 0.67, 1.43, wall)
    _plank(0, 2.06, 0, 1.21, 0.38, 1.43, wall)
    _plank(0, 2.32, 0, 0.67, 0.27, 1.43, wall)
    for s in [-1, 1]:
        for i in 2:
            _plank(s*(0.724+0.084*i), 1.80+0.055*i, 0, 0.909, 0.19, 1.602+0.019*i, accent if not i else SNOW, -s*1.10)
            _plank(s*0.285, 2.318+0.115*i, 0, 0.77, 0.19, 1.649+0.021*i, accent if not i else SNOW, -s*0.43)
        _drop(s*0.12, 1.90, 0.75, 0.415, 0.643, 0.19, BERRY, -s*0.63)
        _drop(s*0.143, 2.07, 0.84, 0.09, 0.12, 0.02, CREAM)
        _plank(s*0.54, 1.56, 0.746, 0.08, 0.52, 0.065, OAK, -s*0.55)
    _plank(0, 1.4, 0.748, 1.78, 0.08, 0.06, CREAM)
    for i in 5:
        _drop(0, 2.561, -0.64+i*0.32, 0.271, 0.229, 0.39, SNOW)

func _hatter():
    _part(DISC, Vector3(0, 1.41, 0), Vector3(2.17, 0.19, 1.68), accent)
    _part(DISC, Vector3(0, 1.54, 0), Vector3(2.09, 0.087, 1.57), SNOW)
    _part(DISC, Vector3(-0.07, 2, 0), Vector3(1.35, 1.34, 1.24), accent, 0.11)
    _part(DISC, Vector3(-0.036, 1.74, 0), Vector3(1.43, 0.23, 1.29), wall, 0.11)
    _plank(-0.04, 1.74, 0.65, 0.37, 0.32, 0.06, GOLD, 0.11)
    _plank(-0.04, 1.74, 0.69, 0.23, 0.185, 0.04, OAK, 0.11)
    _drop(-0.14, 2.69, 0, 1.58, 0.31, 1.39, SNOW, 0.11)
    _drop(0.55, 2.19, 0.44, 0.229, 0.89, 0.11, BERRY, -0.53)
    _plank(0.52, 2.14, 0.505, 0.043, 0.88, 0.04, CREAM, -0.53)
    _drop(0.36, 1.83, 0.596, 0.23, 0.23, 0.12, GOLD)

func _candles():
    _cornice(1.44)
    for i in 3:
        var x := (i-1)*0.587
        var top: float = [2.34, 3.06, 2.62][(i + variant)%3]
        var wax: Color = [accent, CREAM, BERRY][i]
        _part(DISC, Vector3(x, (1.54+top)/2, 0), Vector3(0.56, top-1.54, 0.56), wax)
        for y in [1.67, top-0.19]:
            _part(DISC, Vector3(x, y, 0), Vector3(0.587, 0.092, 0.59), GOLD)
        _drop(x, top, 0, 0.65, 0.17, 0.65, SNOW)
        _drop(x, top+0.304, 0, 0.32, 0.52, 0.31, GLASS, -0.19)

func _bookshop():
    for i in 3:
        var y := 1.53 + i * 0.38
        var x: float = [0.04, -0.09, 0.11][i]
        var binding: Color = [accent, wall, PINE][i]
        for s in [-1, 1]:
            _plank(x, y+s*0.16, 0, 1.90, 0.066, 1.44, binding)
        _plank(x, y, 0, 1.83, 0.31, 1.39, CREAM)
        _part(DISC, Vector3(x, y, 0.68), Vector3(0.375, 1.90, 0.31), binding, PI/2)
        for j in [-1, 1]:
            _plank(x+j*0.72, y, 0.81, 0.07, 0.29, 0.05, GOLD)
        _plank(x, y, 0.821, 0.67, 0.146, 0.04, GOLD)
    _plank(0.11, 2.481, 0, 1.90, 0.121, 1.444, SNOW)
    _drop(0.10, 2.53, 0, 1.93, 0.21, 1.59, SNOW)

func _toys():
    _plank(0, 1.67, 0, 1.4, 0.82, 1.43, wall)
    for i in 3:
        _plank((i-1)*0.38, 2.14, 0, 0.24, 0.234, 1.43, accent)
        _plank((i-1)*0.38, 2.30, 0, 0.27, 0.096, 1.51, SNOW)
    for s in [-1, 1]:
        _part(DISC, Vector3(s*0.708, 1.84, 0), Vector3(0.69, 1.08, 1.42), accent)
        _part(CAP, Vector3(s*0.708, 2.43, 0), Vector3(0.768, 0.86, 1.63), BERRY)
        _part(CAP, Vector3(s*0.708, 2.55, 0), Vector3(0.68, 0.77, 1.53), SNOW)
        _drop(s*0.708, 2.99, 0, 0.18, 0.19, 0.18, GOLD)
        _drop(s*0.708, 1.73, 0.69, 0.18, 0.37, 0.12, GLASS)
    _plank(0, 1.74, 0.72, 0.33, 0.33, 0.05, GOLD, PI/4)

func _post():
    _plank(0, 1.64, 0, 1.89, 0.79, 1.43, wall)
    for i in 2:
        _plank(-0.08, 2.05+i*0.13, 0, 1.955, 0.18, 1.59+0.021*i, OAK if not i else SNOW, -0.24)
    _plank(0.64, 1.938, 0, 0.71, 1.41, 1.46, accent)
    _plank(0.64, 2.67, 0, 0.83, 0.13, 1.52, GOLD)
    _plank(0.64, 2.77, 0, 0.89, 0.11, 1.59, SNOW)
    _plank(0.64, 2.28, 0.741, 0.46, 0.46, 0.044, GLASS)
    if variant % 2:
        _plank(0.64, 3.05, 0, 0.061, 0.67, 0.061, GOLD)
        _plank(0.346, 3.18, 0, 0.55, 0.291, 0.071, BERRY)
        _drop(0.64, 3.413, 0, 0.107, 0.103, 0.106, GOLD)
    for side in [-1, 1]:
        _plank(0.64, 2.28, 0.779, 0.49, 0.048, 0.04, OAK, side*PI/4)
    _plank(-0.32, 1.683, 0.729, 0.861, 0.443, 0.046, CREAM)
    for side in [-1, 1]:
        _plank(-0.32+0.206*side, 1.784, 0.763, 0.498, 0.039, 0.036, OAK, side*0.50)
    _drop(-0.32, 1.69, 0.77, 0.15, 0.15, 0.08, BERRY)
