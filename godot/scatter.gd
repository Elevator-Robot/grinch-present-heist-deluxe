extends Node3D
## Local, purely cosmetic fragments. The village advances these with its own clock.

const LIMIT = 42
const RED = "#ef3552"
const WHITE = "#fff5da"
const BLOCKS = [RED, "#51dfbb", "#ffbf38", "#af7cdf", "#4393df"]

class Piece extends Node3D:
    var velocity: Vector3
    var spin: Vector3
    var life: float

var pieces: Array[Piece] = []
var rng := RandomNumberGenerator.new()
var sphere := SphereMesh.new()
var disk := CylinderMesh.new()
var cube := BoxMesh.new()
var paints := {}

func _init():
    sphere.radial_segments = 10
    sphere.rings = 5
    disk.radial_segments = 14
    disk.height = 1
    reset()

func _part(piece: Piece, mesh: Mesh, color: String, size: Vector3, offset := Vector3.ZERO):
    if not paints.has(color):
        var paint := StandardMaterial3D.new()
        paint.albedo_color = Color(color)
        paints[color] = paint
    var part := MeshInstance3D.new()
    part.mesh = mesh
    part.material_override = paints[color]
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    piece.add_child(part)
    part.position = offset
    part.scale = size
    return part

func _decorate(p: Piece, kind: String, i: int):
    match kind:
        "sweets":
            _part(p, disk, RED, Vector3(0.185, 0.065, 0.185))
            for j in 3:
                _part(p, cube, WHITE, Vector3(0.176, 0.07, 0.028)).rotation.y = j * PI / 3
        "cookies":
            _part(p, disk, "#e5a153", Vector3(0.215, 0.062, 0.215))
            for j in 3:
                var a := j * TAU / 3
                _part(p, sphere, "#593137", Vector3(0.05, 0.083, 0.05), Vector3(cos(a), 0, sin(a)) * 0.057)
        "toys":
            _part(p, cube, BLOCKS[i % BLOCKS.size()], Vector3.ONE * 0.148)
            _part(p, disk, WHITE, Vector3(0.072, 0.155, 0.072))
        "berries":
            _part(p, sphere, RED, Vector3.ONE * 0.138)
            _part(p, sphere, "#349456", Vector3(0.1, 0.04, 0.059), Vector3(0.03, 0.065, 0))
        "mail":
            _part(p, cube, WHITE, Vector3(0.255, 0.023, 0.16))
            for side in [-1, 1]:
                _part(p, cube, "#dc995d", Vector3(0.14, 0.025, 0.015), Vector3(side * 0.061, 0, -0.035)).rotation.y = side * 0.52
            _part(p, disk, RED, Vector3(0.065, 0.041, 0.065))
        "snow":
            _part(p, sphere, "#f1fdff", Vector3.ONE * rng.randf_range(0.105, 0.235))

func burst(at: Vector3, kind: String, direction: Vector2):
    var heading := direction.angle()
    for i in 6:
        if pieces.size() >= LIMIT:
            pieces.pop_front().queue_free()
        var p := Piece.new()
        var v := Vector2.from_angle(heading + (i - 2.5) * 0.48 + rng.randf_range(-0.15, 0.15))
        p.velocity = Vector3(v.x, 0, v.y) * rng.randf_range(0.8, 2.1)
        p.velocity.y = rng.randf_range(1.3, 2.7)
        p.spin = Vector3(rng.randf_range(-8, 8), 5, rng.randf_range(-7, 7))
        p.life = rng.randf_range(1.48, 1.94)
        p.position = at
        _decorate(p, kind, i)
        add_child(p)
        pieces.append(p)

func tick(delta: float):
    for i in range(pieces.size() - 1, -1, -1):
        var p := pieces[i]
        p.life -= delta
        if p.life <= 0.0:
            pieces.remove_at(i)
            p.queue_free()
            continue
        p.velocity.y -= 9.8 * delta
        p.position += p.velocity * delta
        p.rotation += p.spin * delta
        if p.position.y < 0.073:
            p.position.y = 0.073
            p.velocity *= Vector3(0.68, -0.42, 0.68)
            p.spin *= 0.52
        p.scale = Vector3.ONE * minf(1.0, p.life / 0.35)

func reset():
    for piece in pieces:
        piece.queue_free()
    pieces.clear()
    rng.seed = 53179
