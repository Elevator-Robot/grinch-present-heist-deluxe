extends Node3D
## A little stitched doll. One vertex-colored mesh per moving part, shared
## across the families. Patterns and joint offsets are in centimeters.

const INK = "#241b32"
const WOOL = "#fff2cf"
const GOLD = "#ffc044"
const BOOT = "#482638"
const MINT = "#67df9f"
const CREAM = "#fff5cf"

static var patterns := {}
var hero: bool
var role: int
var coat: String
var scarf: String
var skin: String
var hair: String

var chest: Node3D
var head: Node3D
var eyes: Node3D
var scarf_tip: Node3D
var tail: Node3D
var grin: Node3D
var sack: Node3D
var haul := 0
var delight := 0.0
var prank_time := 0.0
var pom: Node3D
var arms: Array[Node3D]
var boots: Array[Node3D]
var brows: Array[Node3D]
var time := 0.0
var stride := 0.0
var gait := 0.0
var crouch := 0.0
var dash := 0.0

# Cross sections run from hem to crown. Each row gives height, width and
# depth radii, then optional x and z offsets for a bent or asymmetric shape.
class Pattern:
    var surface := SurfaceTool.new()

    func _init():
        surface.begin(Mesh.PRIMITIVE_TRIANGLES)

    func shape(color: String, origin: Vector3, rows: Array, tilt := 0.0, sides := 16, bands := {}):
        surface.set_color(Color(color))
        var basis := Basis(Vector3.BACK, tilt)
        var below := PackedVector3Array()
        for n in rows.size():
            var row = rows[n]
            var turn := Basis.IDENTITY
            if not bands.is_empty():
                if bands.has(n):
                    surface.set_color(Color(bands[n]))
                # Rotate the cross section to follow the tangent of the tail.
                var a = rows[maxi(0, n - 1)]
                var b = rows[mini(n + 1, rows.size() - 1)]
                turn = Basis(Vector3.BACK, -atan2(b[3] - a[3], b[0] - a[0]))
            var ring := PackedVector3Array()
            var x: float = row[3] if row.size() >= 4 else 0.0
            var z: float = row[4] if row.size() >= 5 else 0.0
            for i in sides:
                var a := TAU * i / sides
                var v := Vector3(x, row[0], z) + turn * Vector3(sin(a) * row[1], 0, cos(a) * row[2])
                ring.append(origin + basis * v)
            if not below.is_empty():
                for i in sides:
                    var j := (i + 1) % sides
                    if ring[i] != ring[j]:
                        surface.add_vertex(below[i])
                        surface.add_vertex(ring[i])
                        surface.add_vertex(ring[j])
                    if below[i] != below[j]:
                        surface.add_vertex(below[i])
                        surface.add_vertex(ring[j])
                        surface.add_vertex(below[j])
            below = ring

    func puff(color: String, at: Vector3, radii: Vector3, tilt := 0.0):
        var rows := [[-radii.y, 0, 0]]
        for i in range(1, 8):
            var a := PI * i / 8
            rows.append([-cos(a) * radii.y, sin(a) * radii.x, sin(a) * radii.z])
        rows.append([radii.y, 0, 0])
        shape(color, at, rows, tilt, 12)

    func finish() -> ArrayMesh:
        var cloth := StandardMaterial3D.new()
        cloth.vertex_color_use_as_albedo = true
        cloth.vertex_color_is_srgb = true
        cloth.albedo_color = Color("#e8e8ed")
        cloth.roughness = 0.83
        surface.set_material(cloth)
        surface.generate_normals()
        surface.index()
        return surface.commit()


func joint(parent: Node3D, at: Vector3, design: Callable) -> Node3D:
    var key := str(-1 if hero else role, ":", design.get_method())
    if not patterns.has(key):
        var part := Pattern.new()
        design.call(part)
        patterns[key] = part.finish()
    var piece := MeshInstance3D.new()
    piece.mesh = patterns[key]
    piece.position = at
    parent.add_child(piece)
    return piece


func setup(is_hero: bool, resident_role: int):
    hero = is_hero
    role = resident_role
    coat = "#de2041" if hero else ["#126175", "#5277e4", "#923974"][role]
    scarf = GOLD if hero else ["#f87835", "#47eaca", "#ffad80"][role]
    skin = MINT if hero else ["#cf805d", "#f9bd93", "#ad5b4a"][role]
    hair = "#142532" if hero else ["#4d2832", "#8d4129", "#382038"][role]
    var rig := Node3D.new()
    add_child(rig)
    rig.scale = Vector3.ONE * (0.008 if not hero and role == 1 else 0.01)
    chest = joint(rig, Vector3(0, 19, 0), parka)
    head = joint(chest, Vector3(0, 45, 0), face)
    if hero:
        pom = joint(head, Vector3(-12, 30, 0), tassel)
        tail = joint(rig, Vector3(6, 21, -9), brush)
        sack = joint(chest, Vector3(-7, 0, -18), satchel)
        grin = joint(head, Vector3(0, -10, 23), smirk)
    eyes = joint(head, Vector3(0, 1, 0), gaze)
    scarf_tip = joint(chest, Vector3(-12, 27, -10), scarf_end)
    for side in [-1, 1]:
        var brow := joint(head, Vector3(side * 9, 8, 23 if hero else 17.5), eyebrow)
        if hero:
            brow.scale.x = side
        brows.append(brow)
        arms.append(joint(chest, Vector3(side * (17 if hero else 16), 21, 0), sleeve))
        boots.append(joint(rig, Vector3(side * 8, 19, 0), leg))
    animate(0, 0, false, false, 0, false, false, false)


func parka(p: Pattern):
    p.shape(coat, Vector3.ZERO, [[-3, 0, 0], [-2, 16, 14], [1, 19, 16], [7, 18, 15],
        [21, 16, 13], [25, 13, 10], [27, 0, 0]])
    p.shape(WOOL if hero else scarf, Vector3.ZERO, [[-2, 16, 14], [-1, 19, 16],
        [2, 19.5, 16.5], [3, 18, 15]])
    for y in [8, 16]:
        p.puff(GOLD, Vector3(0, y, 16 - y * 0.13), Vector3(1.8, 1.8, 1.5))
    p.puff(scarf, Vector3(0, 27, 0), Vector3(20, 6, 17), -0.09)
    p.puff(scarf, Vector3(-10, 20, 11), Vector3(4, 11, 3), -0.25)
    if hero:
        p.shape(BOOT, Vector3.ZERO, [[6, 17, 14], [7, 19, 16], [12, 18, 15], [13, 17, 14]])
        p.puff(GOLD, Vector3(0, 9, 16), Vector3(4, 4, 1))
        p.puff(BOOT, Vector3(0, 9, 17), Vector3(2, 2, 1))


# Gathered satchel with a cinch and a four-pointed embroidered star.
func satchel(p: Pattern):
    p.shape("#a55129", Vector3.ZERO, [[0, 0, 0], [1, 9, 7], [6, 13, 10],
        [14, 13, 10], [21, 6, 6], [23, 4, 4], [29, 9, 9], [30, 0, 0]])
    p.puff(GOLD, Vector3(0, 23, 0), Vector3(7, 3, 7))
    p.shape(WOOL, Vector3(0, 11, -10), [[-6, 0, 0], [-1, 1.5, 1], [0, 5, 1],
        [1, 1.5, 1], [6, 0, 0]], 0.2)


func carry(presents: int):
    if presents != haul:
        delight = 1.0 if presents > haul else 0.0
        haul = presents


func sleeve(p: Pattern):
    p.puff(coat, Vector3(0, -7, 0), Vector3(6.8, 12, 7))
    p.puff(WOOL, Vector3(0, -15, 1), Vector3(7, 3.5, 7))
    p.puff(scarf, Vector3(0, -20, 2), Vector3(6, 6.5, 6))
    p.puff(scarf, Vector3(0, -19, 7), Vector3(3, 4, 3))


func leg(p: Pattern):
    p.puff(INK, Vector3(0, -5, 0), Vector3(5.5, 10, 5.5))
    p.shape(BOOT, Vector3.ZERO, [[-19, 0, 0], [-19, 6, 9, 0, 3], [-17, 7, 10, 0, 3],
        [-13, 7, 10, 0, 3], [-10, 6, 6], [-8, 6, 6], [-8, 0, 0]])
    p.puff(WOOL, Vector3(0, -8, 0), Vector3(6.5, 2, 6.5))


func scarf_end(p: Pattern):
    p.shape(scarf, Vector3.ZERO, [[-26, 0, 0], [-25, 5, 2], [-16, 5, 2, 2],
        [-5, 4, 2], [0, 4, 2], [1, 0, 0]])
    p.puff(WOOL, Vector3(1, -21, 0), Vector3(5.5, 1.5, 2.5))


func tassel(p: Pattern):
    p.puff(WOOL, Vector3(-10, 0, -1), Vector3.ONE * 8)


func gaze(p: Pattern):
    for side in [-1, 1]:
        var x: float = side * 9.0
        if hero:
            p.puff("#ffefb0", Vector3(x, 1, 18.9), Vector3(7.6, 8, 4), -side * 0.2)
            p.puff("#8d3e14", Vector3(x * 0.83, 1, 21), Vector3(5.1, 6.6, 3))
            p.puff(INK, Vector3(x * 0.81, 1.5, 22.3), Vector3(4.1, 5.6, 2.4))
            p.puff("#ffffff", Vector3(x * 0.81 - 1.4, 3, 24.6), Vector3.ONE * 1.4)
            continue
        p.puff(INK, Vector3(x, 0, 18.9), Vector3(3.3, 4.8, 2.2))
        p.puff("#ffffff", Vector3(x - 0.8, 1.7, 20.8), Vector3.ONE * 1.2)


func eyebrow(p: Pattern):
    if hero:
        p.shape(hair, Vector3.ZERO, [[-9, 0, 0], [-7, 2.6, 2], [-2, 2.8, 2.2],
            [5, 2, 1.8, 0, -2], [11, 0, 0, 1.8, -5]], -PI / 2)
    else:
        p.puff(hair, Vector3.ZERO, Vector3(4.6, 1.4, 1.7))


func brush(p: Pattern):
    # Sweep the brush up and over in a crook. The cream tip curls back in.
    var arc := [[0, 0, 0, -5], [0, 6, 6, 0], [-2, 9, 9, 12], [1, 12, 12, 24],
        [4, 13, 13, 30], [9, 14, 14, 35], [16, 15, 15, 39], [23, 16, 16, 42],
        [30, 17, 17, 44], [37, 18, 18, 45], [43, 18, 18, 45], [48, 18, 17, 44.5],
        [53, 17.5, 17, 43], [58, 16, 16, 40], [62, 15, 15, 36], [65, 14, 14, 31],
        [66, 12, 12, 26], [65, 10, 10, 21], [62, 8, 8, 17], [56, 5, 5, 15],
        [51, 3, 3, 16], [47, 0, 0, 22]]
    p.shape("#2dab83", Vector3.ZERO, arc, 0, 24, {8: MINT, 17: CREAM})


func smirk(p: Pattern):
    p.shape(INK, Vector3.ZERO, [[-11, 0, 0, -2, -3], [-7, 2, 1.5, 0, -1],
        [-1, 4.2, 2, 0.5], [6, 3.4, 1.5, -0.8, -0.5], [10, 2, 1, -3, -2],
        [14, 0, 0, -7, -6]], -PI / 2)
    for side in [-1, 1]:
        p.shape("#fffaf2", Vector3(side * 1.9, 0, 2), [[-2, 0, 0], [-1, 1.7, 1],
            [3, 1.9, 1], [4, 0, 0]], side * 0.08)


func squirrel(p: Pattern):
    for side in [-1, 1]:
        var ear := Vector3(side * 22, 14, 1)
        p.puff("#259471", ear, Vector3(8.2, 15, 5), -side * 0.46)
        p.puff(MINT, ear + Vector3(0, 0, 1), Vector3(8, 14, 5), -side * 0.46)
        p.puff("#d66d45", ear + Vector3(0, 0, 4), Vector3(5.6, 10, 3), -side * 0.46)
        p.puff("#ffb865", ear + Vector3(0, -2, 5), Vector3(4, 7, 2.4), -side * 0.46)
        p.puff(MINT, Vector3(side * 16, -6, 10), Vector3(10, 9, 9), side * 0.3)
        p.puff(CREAM, Vector3(side * 10, -8, 14), Vector3(11.5, 8, 7), side * 0.2)
        p.puff(CREAM, Vector3(side * 4, -5, 19), Vector3(8, 5.3, 6))
    p.puff(CREAM, Vector3(0, -12, 15), Vector3(13, 6, 7))
    p.shape(INK, Vector3(0, -3, 25), [[-4, 0, 0], [-1, 4.5, 2.8], [2, 5.3, 3],
        [3.5, 3.6, 2], [4, 0, 0]])
    p.puff("#74828d", Vector3(-1.5, -1, 27.7), Vector3(1.6, 0.8, 0.5))
    p.shape(coat, Vector3.ZERO, [[13, 20, 17], [17, 23, 19], [24, 20, 16, -2],
        [30, 14, 11, -7], [32, 9, 8, -13], [31, 0, 0, -21]])
    p.shape(WOOL, Vector3.ZERO, [[10, 20, 17], [11, 23, 20], [14, 24, 21],
        [18, 24, 20], [19.5, 20, 16]], -0.04)


func face(p: Pattern):
    p.shape(skin, Vector3.ZERO, [[-18, 0, 0], [-17, 11, 11], [-13, 19, 16],
        [-7, 23, 19], [0, 23, 20], [9, 22, 18], [16, 17, 14], [20, 0, 0]], 0, 24)
    if hero:
        squirrel(p)
        return
    for side in [-1, 1]:
        p.puff("#ff8572", Vector3(side * 15, -5, 14), Vector3(4, 2, 2))
        p.puff(skin, Vector3(side * 22, 0, 0), Vector3(5, 6, 4))
    p.puff("#e47657", Vector3(0, -4, 22), Vector3(4, 3, 3))
    if role != 0:
        p.shape(INK, Vector3(1, -9, 18), [[-5, 0, 0, 1.5], [-3, 1, 1],
            [0, 1, 1, -0.5], [4, 1, 1, 0.5], [6, 0, 0, 3]], PI / 2, 8)
    resident_style(p)


func resident_style(p: Pattern):
    p.puff(hair, Vector3(0, 5, -7), Vector3(24, 20, 16))
    p.puff(hair, Vector3(-9, 13, 13), Vector3(14, 6, 6), 0.22)
    if role == 0:
        p.puff(hair, Vector3(0, -11, 5), Vector3(22, 11, 13))
        for side in [-1, 1]:
            p.puff(hair, Vector3(side * 7, -8, 19), Vector3(9, 4, 5), -side * 0.22)
        p.shape("#e39c37", Vector3(0, 0, -2), [[12, 23, 22], [22, 24, 21], [28, 19, 17],
            [31, 10, 10], [32, 0, 0]])
        p.shape(scarf, Vector3(0, 0, -2), [[13, 21, 18], [14, 25, 22], [17, 26, 23],
            [19, 24, 22], [20, 22, 20]])
    elif role == 1:
        for side in [-1, 1]:
            p.puff(hair, Vector3(side * 26, 13, -11), Vector3.ONE * 11)
            p.puff(scarf, Vector3(side * 24, 1, 0), Vector3(6, 11, 11))
            p.puff(WOOL, Vector3(side * 27, 2, 0), Vector3(5, 8, 8))
        p.puff(scarf, Vector3(0, 10, 0), Vector3(25, 16, 5))
    else:
        p.puff(hair, Vector3(3, 22, -12), Vector3.ONE * 13)
        p.puff(scarf, Vector3(6, 22, 0), Vector3(8, 4, 5), -0.3)
        for side in [-1, 1]:
            p.puff(GOLD, Vector3(side * 23, -7, 3), Vector3.ONE * 3.5)
            p.puff(GOLD, Vector3(side * 10, 1, 18), Vector3(8, 8, 1.5))
            p.puff(skin, Vector3(side * 10, 1, 18.8), Vector3(6.4, 6.4, 1))
        p.puff(GOLD, Vector3(0, 2, 19), Vector3(4, 1, 1))


func prank():
    prank_time = 0.36


func animate(delta: float, speed: float, sneaking: bool, dashing: bool, alert: float,
        chasing: bool, listening: bool, protected_now: bool):
    time += delta
    # Snap forward in a tenth of a second, then ease back into the current stride.
    prank_time = maxf(0.0, prank_time - delta)
    var shove := smoothstep(0.0, 0.10, 0.36 - prank_time) * smoothstep(0.0, 0.26, prank_time)
    # Drive feet by distance travelled so a stopped actor never walks in place.
    stride += minf(speed, 240.0) * delta * TAU / (48.0 if sneaking else 72.0)
    gait = move_toward(gait, clampf(speed / 100, 0, 1), delta * 13)
    crouch = move_toward(crouch, float(sneaking and not dashing), delta * 9)
    dash = move_toward(dash, float(dashing), delta * 16)
    var swing := sin(stride) * gait
    var step := absf(cos(stride)) * gait
    var breath := sin(time * 3) * (1 - gait)
    var lean := 0.16 * gait + 0.2 * crouch + 0.39 * dash
    chest.position.y = 19 + 3 * step + breath - 7 * crouch
    chest.rotation = Vector3(lean, swing * 0.16, swing * 0.05)
    head.rotation.x = -0.28 - lean * 0.7 + 0.05 * step + 0.14 * crouch
    head.rotation.z = 0.29 if listening else (-0.1 * swing + 0.04 * breath)
    head.rotation.y = sin(time * 1.6) * 0.11 * (1 - gait) if hero else 0.0
    if hero:
        chest.rotation.x += 0.12
        head.rotation.x -= 0.09
        head.rotation.z -= 0.075 * (1 - gait)
        # Every stolen parcel plumps the bag and briefly widens the grin.
        delight = maxf(0, delight - delta * 1.6)
        var bounce := sin(PI * delight)
        var fullness := haul / 9.0
        var girth := 1.0 + 0.52 * fullness + 0.21 * bounce
        sack.scale = Vector3(girth, 1.0 + 0.18 * fullness, girth)
        sack.position = Vector3(-7 - 3 * fullness, step * 2 + bounce * 4, -18 - 6 * fullness)
        sack.rotation.z = 0.12 * swing
        grin.scale.x = 1.0 + 0.26 * bounce + 0.18 * shove
        grin.scale.y = 0.9 + 0.14 * sin(time * 4) + 0.2 * dash
        grin.rotation.z = 0.08 + 0.05 * breath + 0.19 * shove
        tail.rotation.y = 0.94 + 0.11 * sin(time * 3) + 0.14 * swing
        tail.rotation.z = 0.04 * breath + 0.10 * sin(stride * 2 - 0.8) * gait - 0.35 * dash
        tail.position.y = 22 + 2 * step - 3 * crouch + 3 * dash
        pom.rotation.z = -0.3 * step + 0.18 * sin(time * 4) + 0.15 * crouch
    scarf_tip.rotation.x = 0.65 + gait * 0.61 + step * 0.22 - 0.18 * dash
    scarf_tip.rotation.z = -0.49 + 0.14 * sin(time * 5)
    var blink := clampf(absf(fmod(time + role, 3.7) - 3.4) * 12, 0.08, 1)
    eyes.scale.y = blink * (1.25 if listening or alert > 0 else 1.0 - crouch * 0.32)
    for i in 2:
        var side := i * 2 - 1
        var lift := maxf(0.0, side * cos(stride)) * gait
        # Rock from the sole, allowing for the longer toe on a trailing step.
        var pitch := -side * 0.49 * swing + 0.34 * dash
        var contact := 12 if pitch > 0 else -6
        boots[i].rotation.x = pitch
        boots[i].position.x = side * (8 + crouch * 3)
        boots[i].position.y = 19 * cos(pitch) + contact * sin(pitch) + lift * 4
        arms[i].rotation.x = side * swing * (0.78 - dash * 0.57) + dash * 0.68 - crouch * 0.8
        arms[i].rotation.z = side * (0.22 + 0.16 * step + 0.26 * crouch + 0.15 * dash)
        if hero:
            arms[i].rotation.x -= 0.42 * (1.0 - gait)
            if shove > 0:
                arms[i].rotation.x = lerpf(arms[i].rotation.x, -1.48 - lean if i else 0.68, shove)
            brows[i].rotation.z = side * (0.35 + 0.12 * crouch + 0.09 * dash)
            brows[i].position.y = 7 + i * (2.1 + breath) + (1 if protected_now else 0)
        else:
            brows[i].rotation.z = side * (0.45 if chasing else -0.08)
            brows[i].position.y = 8 + (2 if listening or alert > 0 else 0)
