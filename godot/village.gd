extends Node3D
## All outdoor locations share simulation coordinates, from sight and collisions
## to the little trail map. Crossing a district never resets a pursuit.
const BOUNDS = Rect2(-1320, -1050, 3600, 2600)
const BELLS = [Vector2(-715, 355), Vector2(480, -570), Vector2(1675, 355)]
const STAR_TREE = Vector2(480, -760)
const MILL = Vector2(1680, 110)
const SLEIGH = Vector2(965, 622)
const LAMPS = [Vector2(89, 383), Vector2(871, 383)]
const SNOWMAN = Vector2(849, 510)
const TRAILS = [
    [Vector2(-715, 440), Vector2(-260, 495), Vector2(70, 455), Vector2(480, 445), Vector2(900, 455), Vector2(1270, 515), Vector2(1675, 440)],
    [Vector2(-715, 440), Vector2(-1120, 390), Vector2(-1150, 85), Vector2(-900, -110), Vector2(-455, -415), Vector2(20, -570), Vector2(480, -490), Vector2(980, -570), Vector2(1415, -410), Vector2(1890, -70), Vector2(1960, 315), Vector2(1675, 440)],
    [Vector2(-715, 440), Vector2(-560, 855), Vector2(5, 1120), Vector2(480, 1030), Vector2(1010, 1140), Vector2(1490, 910), Vector2(1675, 440)],
    [Vector2(340, 445), Vector2(340, 95), Vector2(220, -160), Vector2(480, -490)],
    [Vector2(620, 445), Vector2(620, 95), Vector2(740, -160), Vector2(480, -490)],
    [Vector2(480, 445), Vector2(560, 770), Vector2(480, 1030)]
]

var game
var cottages := preload("res://cottages.gd").new()
var landmarks := preload("res://landmarks.gd").new()
var streets := preload("res://streets.gd").new()
var forest := preload("res://snowfield.gd").new()
var mischief := preload("res://mischief.gd").new()
var houses: Array[Node3D] = []
var lamps: Array[Node3D] = []
var pines: Array[Node3D] = []
var chimes: Array[Node3D] = []
var bell_lights: Array[OmniLight3D] = []
var notes := AudioStreamPlayer.new()
var snowman: Node3D
var hat := Node3D.new()
var fall_time := 0.0
var solids: Array[Rect2] = []
var occluders := []
var cutaway := ShaderMaterial.new()
var actors := PackedVector3Array()
var ringing := [0.0, 0.0, 0.0]
var cleared := [false, false, false]

func build(g):
    game = g
    add_child(mischief)
    # A short synthesized chime. The note identifies the stop on the trail.
    var sound := AudioStreamWAV.new()
    sound.format = AudioStreamWAV.FORMAT_16_BITS
    sound.mix_rate = 22050
    var data := PackedByteArray()
    data.resize(sound.mix_rate * 2)
    for sample in sound.mix_rate:
        var t := float(sample) / sound.mix_rate
        var phase := TAU * 659.25 * t
        var wave := sin(phase) + 0.35 * sin(phase * 2.02) + 0.12 * sin(phase * 4.16)
        data.encode_s16(sample * 2, int(wave * 6500 * exp(-5*t) * minf(t*200, 1)))
    sound.data = data
    notes.stream = sound
    add_child(notes)
    actors.resize(g.guards.size() + 1)
    cutaway.shader = preload("res://cutaway.gdshader")
    for i in 3:
        var plot := Vector2(g.HOUSE_X[i], 205)
        houses.append(place(cottages.house(g, i, false), plot, Vector2(200, 160), 345, "door"))
        var bell := place(landmarks.bell(g), BELLS[i], Vector2(40, 40), 140)
        chimes.append(bell.get_node("Chime"))
        var light := OmniLight3D.new()
        light.light_color = Color("#ffbc3e")
        light.omni_range = 1.8
        light.position = bell.position + Vector3(0, 0.68, 0.22)
        light.visible = false
        add_child(light)
        bell_lights.append(light)
        place(landmarks.stall(g, i), Vector2(-985 + 230 * i, 135), Vector2(150, 94), 215, mischief.STALLS[i])
    place(landmarks.mill(g), MILL, Vector2(182, 182), 355, "mill")
    place(cottages.sleigh(g), SLEIGH, Vector2(140, 65), 0, "sleigh")
    streets.build(self)
    forest.build(self)
    for point in LAMPS:
        lamps.append(place(_lamp(), point))
    snowman = place(_snowman(), SNOWMAN)

func place(node: Node3D, point: Vector2, size := Vector2.ZERO, height := 0.0, trick := "") -> Node3D:
    node.position = game.world_pos(point)
    add_child(node)
    if size != Vector2.ZERO:
        var base := Rect2(point - size * 0.5, size)
        if not trick.is_empty():
            mischief.register(node, base, trick)
        if point != MILL:
            solids.append(base.grow(10))
        if height == 0.0:
            return node
        # Keep the model and its collision fixed. Only clip the portion of
        # tall scenery between the camera and the hero, including moving parts.
        var behind := Rect2(base.position - Vector2(0, height*2), Vector2(size.x, height*2 + size.y))
        var margin := maxf(38, height * 0.36)
        occluders.append({"node": node, "zone": behind.grow_individual(margin, margin, margin, 0), "active": false})
    return node

func blocked(p: Vector2) -> bool:
    for rect in solids:
        if rect.has_point(p):
            return true
    return round_cover(p, p)

func _crosses(origin: Vector2, target: Vector2, center: Vector2, radius: float) -> bool:
    var nearest := origin if origin == target else Geometry2D.get_closest_point_to_segment(center, origin, target)
    return nearest.distance_squared_to(center) < radius * radius

# A toppled prop stops blocking both footsteps and sight immediately.
func round_cover(origin: Vector2, target: Vector2) -> bool:
    if _crosses(origin, target, MILL, 101):
        return true
    for lamp in lamps.size():
        if not game.lamps_down[lamp] and _crosses(origin, target, LAMPS[lamp], 16):
            return true
    return not game.snowman_down and _crosses(origin, target, SNOWMAN, 32)

func near_bell(p: Vector2, bells: Array) -> int:
    for i in BELLS.size():
        if not bells[i] and p.distance_to(BELLS[i]) < 105:
            return i
    return -1

func reset():
    mischief.reset(self)
    fall_time = 0.0
    ringing.fill(0.0)
    notes.stop()
    for light in bell_lights:
        light.visible = false

func ring(index: int):
    ringing[index] = 1.5
    bell_lights[index].visible = true
    chime([0.794, 1.0, 1.189][index])

func chime(pitch: float):
    notes.pitch_scale = pitch
    # A dummy mixer has no output and may retain unfinished playbacks on exit.
    if AudioServer.get_driver_name() != "Dummy":
        notes.play()

func _clip(node: MeshInstance3D, active: bool):
    if active:
        if node.material_override:
            node.set_meta("original", node.material_override)
        node.material_override = cutaway
    else:
        node.material_override = node.get_meta("original") if node.has_meta("original") else null
    for child in node.get_children():
        _clip(child, active)

func update_view(delta: float):
    var points := [game.player]
    for guard in game.guards:
        if guard.room < 0 and guard.pos.distance_squared_to(game.player) < 900*900:
            points.append(guard.pos)
    for i in points.size():
        actors[i] = game.world_pos(points[i]) + Vector3.UP * 0.55
    cutaway.set_shader_parameter("actors", actors)
    cutaway.set_shader_parameter("actor_count", points.size())
    for entry in occluders:
        var active := false
        for point in points:
            if entry.zone.has_point(point):
                active = true
                break
        if entry.active != active:
            entry.active = active
            _clip(entry.node, active)
    for i in houses.size():
        if cleared[i] != game.cleared[i]:
            cleared[i] = game.cleared[i]
            var replacement = cottages.house(game, i, cleared[i])
            houses[i].mesh = replacement.mesh
            replacement.free()
        ringing[i] = maxf(0, ringing[i] - delta)
        chimes[i].rotation.z = sin(ringing[i] * TAU * 2) * ringing[i] * 0.4
    landmarks.sails.rotation.z = game.clock * 0.55
    mischief.tick(delta, self)
    for i in 2:
        pines[i].rotation.z = 0.19 if game.pines_shaken[i] else 0.0
        lamps[i].rotation.z = -1.48 if game.lamps_down[i] else 0.0
        lamps[i].position.y = 0.11 if game.lamps_down[i] else 0.0
    _tumble(delta)

func _tumble(delta: float):
    if game.snowman_down and fall_time == 0.0:
        mischief.scatter.burst(snowman.position + Vector3.UP * 0.55, "snow", Vector2.LEFT)
    fall_time = minf(1.0, fall_time + delta / 0.86) if game.snowman_down else 0.0
    var tip := smoothstep(0.0, 0.52, fall_time)
    snowman.rotation.z = 1.45 * tip
    snowman.position.y = 0.20 * tip
    # The hat keeps flying after the snowman hits the ground.
    var t := fall_time
    hat.position = game.world_pos(SNOWMAN) + Vector3(-1.12*t, lerpf(0.76, 0.04, t) + 4*t*(1-t), 0.28*t)
    hat.rotation.z = TAU * t

func district(p: Vector2) -> String:
    if p.y < -265:
        return "Starlight Ridge"
    if p.y > 815:
        return "Holly Hollow"
    if p.x < -150:
        return "Peppermint Fair"
    if p.x > 1140:
        return "Windmill Way"
    return "Lantern Lane"

func _lamp() -> Node3D:
    var post := Node3D.new()
    var iron := "#284058"
    game.box(post, Vector3(0, 0.49, 0), Vector3(0.068, 0.98, 0.068), iron)
    for y in [0.08, 0.78, 1.07]:
        game.box(post, Vector3(0, y, 0), Vector3(0.17, 0.08, 0.17), iron)
    game.box(post, Vector3(0, 0.94, 0), Vector3(0.15, 0.25, 0.15), "#ffcf62")
    for side in [-1, 1]:
        game.box(post, Vector3(0.083 * side, 0.94, 0.08), Vector3(0.02, 0.26, 0.02), iron)
        game.ball(post, Vector3(0.06 * side, 0.68, 0.06), 0.06, "#df3045", Vector3(1, 0.7, 0.6))
    game.cone(post, Vector3(0, 1.16, 0), 0.20, 0.17, iron)
    game.cone(post, Vector3(0, 1.20, 0), 0.18, 0.15, "#fffaff")
    var light := OmniLight3D.new()
    light.position.y = 0.95
    light.light_color = Color("#ffbc54")
    light.light_energy = 0.70
    light.omni_range = 1.95
    post.add_child(light)
    return post

func _snowman() -> Node3D:
    var snow := Node3D.new()
    game.ball(snow, Vector3(0, 0.22, 0), 0.26, "#eefaff")
    game.ball(snow, Vector3(0, 0.58, 0), 0.20, "#fffaff")
    game.ball(snow, Vector3(0, 0.43, 0), 0.20, "#eb3249", Vector3(1, 0.35, 1))
    game.box(snow, Vector3(-0.09, 0.34, 0.22), Vector3(0.08, 0.2, 0.05), "#eb3249")
    for side in [-1, 1]:
        game.ball(snow, Vector3(side * 0.073, 0.63, 0.18), 0.024, "#23304c")
        var arm = game.box(snow, Vector3(0.28 * side, 0.35, 0), Vector3(0.29, 0.035, 0.035), "#653246")
        arm.rotation.z = 0.43 * side
    for y in [0.16, 0.26, 0.33]:
        game.ball(snow, Vector3(0, y, 0.25), 0.022, "#23304c")
    game.cone(snow, Vector3(0, 0.58, 0.25), 0.045, 0.17, "#ff813d").rotation.x = 1.35
    add_child(hat)
    game.ball(hat, Vector3.ZERO, 0.22, "#283353", Vector3(1, 0.18, 1))
    game.box(hat, Vector3(0, 0.08, 0), Vector3(0.24, 0.20, 0.24), "#283353")
    game.box(hat, Vector3(0, 0.04, 0), Vector3(0.25, 0.05, 0.25), "#ffaa3f")
    return snow
