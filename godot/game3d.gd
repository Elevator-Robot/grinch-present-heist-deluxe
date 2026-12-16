extends "res://main.gd"
## 3D presentation and the outdoor extension of the shared heist simulation.

const Puppet = preload("res://puppet.gd")
const Village = preload("res://village.gd")
const BEDROOM_SCALE = Vector3(0.65, 1, 0.65)
const SIGHT_MULTIPLIER = 2.25
var interiors := preload("res://interiors.gd").new()
var village := Village.new()
var viewport3d := SubViewport.new()
var stage3d := Node3D.new()
var camera := Camera3D.new()
var hero3d := Puppet.new()
var resident_models: Array[Node3D] = []
var room_key := ""
var previous_area := Vector2i(-1, 0)
var previous_player := Vector2.ZERO
var weather_time := 0.0
var panel := StyleBoxFlat.new()
var camera_target := Vector3.ZERO
var materials := {}
var lighting := Environment.new()
var sun := DirectionalLight3D.new()
var bells := [false, false, false]

func _ready():
    outdoor_extras_enabled = false
    panel.bg_color = Color("#172542ed")
    panel.set_corner_radius_all(13)
    panel.set_border_width_all(2)
    panel.border_color = Color("#f7d698")
    panel.shadow_color = Color("#10223c42")
    panel.shadow_size = 3
    panel.shadow_offset = Vector2(0, 3)
    # No sprite imports are needed for this scene.
    reset_run()
    state = "intro"
    var container := SubViewportContainer.new()
    container.size = Vector2(960, 600)
    container.stretch = true
    container.mouse_filter = Control.MOUSE_FILTER_IGNORE
    container.show_behind_parent = true
    add_child(container)
    viewport3d.size = Vector2i(960, 600)
    viewport3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    if RenderingServer.get_video_adapter_name().begins_with("llvmpipe"):
        RenderingServer.directional_shadow_atlas_set_size(1024, true)
    else:
        viewport3d.msaa_3d = Viewport.MSAA_2X
    container.add_child(viewport3d)
    var world := Node3D.new()
    viewport3d.add_child(world)
    var env := WorldEnvironment.new()
    lighting.background_mode = Environment.BG_COLOR
    lighting.background_color = Color("#37304b")
    lighting.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    lighting.ambient_light_energy = 0.42
    env.environment = lighting
    world.add_child(env)
    sun.rotation_degrees = Vector3(-52, -32, 0)
    sun.light_color = Color("#fff0d9")
    sun.light_energy = 0.38
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 23
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
    world.add_child(sun)
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    lighting.fog_light_color = Color("#ffbbac")
    lighting.fog_light_energy = 0.85
    lighting.fog_mode = Environment.FOG_MODE_DEPTH
    lighting.fog_depth_begin = 12
    lighting.fog_depth_end = 29
    lighting.fog_density = 0.58
    camera.far = 38
    camera.rotation_degrees.x = -41
    world.add_child(camera)
    camera.current = true
    world.add_child(village)
    village.build(self)
    world.add_child(stage3d)
    hero3d.setup(true, 0)
    world.add_child(hero3d)
    for g in guards:
        var model := Puppet.new()
        model.setup(false, g.role)
        resident_models.append(model)
        world.add_child(model)
    _sync_view(0.0, true)

func reset_run():
    super.reset_run()
    hero3d.prank_time = 0.0
    bells.fill(false)
    say("Find 3 gifts, then escape at the red sleigh.")
    if village.is_inside_tree():
        village.reset()

func outdoor_bounds() -> Rect2:
    return Village.BOUNDS

func at_escape():
    # Keep the old exit corner reachable, without making the entire southeast an exit.
    return Rect2(Village.SLEIGH - Vector2(115, 122), Vector2(205, 135)).has_point(player)

func blocked(p, is_guard = false):
    if room >= 0:
        return super.blocked(p, is_guard)
    return village.blocked(p)

func sight_range(sneaking: bool) -> float:
    return super.sight_range(sneaking) * SIGHT_MULTIPLIER

func has_clear_sight(origin: Vector2, target: Vector2) -> bool:
    if room < 0 and village.round_cover(origin, target):
        return false
    var solids := village.solids if room < 0 else indoor_solids()
    var span := Rect2(origin, target - origin).abs()
    # Elevate the floor rectangles into boxes for an exact segment test.
    # Use simulation coordinates even in the visually scaled bedrooms.
    var start := Vector3(origin.x, 0, origin.y)
    var end := Vector3(target.x, 0, target.y)
    for solid in solids:
        if not span.intersects(solid, true):
            continue
        var box3d := AABB(Vector3(solid.position.x, -1, solid.position.y),
            Vector3(solid.size.x, 2, solid.size.y))
        if box3d.intersects_segment(start, end) != null:
            return false
    return true

func prompt():
    var primary: String = super.prompt()
    if room >= 0 or primary.begins_with("F"):
        return primary
    if village.near_bell(player, bells) >= 0:
        return "F   Ring bell   •   Recharge dash"
    var prank := village.mischief.hint(player)
    if prank.is_empty():
        return primary
    return prank if primary.is_empty() else primary + "   •   " + prank

func topple_snowman():
    # Preserve the existing F actions and their priority over nearby scenery.
    var primary: String = super.prompt()
    if room >= 0 or primary.begins_with("F"):
        if primary.begins_with("F"):
            hero3d.prank()
        super.topple_snowman()
        return
    var index := village.near_bell(player, bells)
    if index < 0:
        village.mischief.trigger(self)
        return
    hero3d.prank()
    bells[index] = true
    dash_cd = 0.0
    var at: Vector2 = Village.BELLS[index]
    poof(at)
    mischief_noise(at)
    village.ring(index)
    say("Bell %d of 3! Dash ready." % bells.count(true))

func mat(hex: String) -> StandardMaterial3D:
    if not materials.has(hex):
        var m := StandardMaterial3D.new()
        m.albedo_color = Color(hex)
        m.roughness = 0.9
        materials[hex] = m
    return materials[hex]

func _part(parent: Node3D, pos: Vector3, mesh: Mesh, color: String) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = mat(color)
    parent.add_child(instance)
    instance.position = pos
    return instance

func box(parent: Node3D, pos: Vector3, dims: Vector3, color: String) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = dims
    return _part(parent, pos, mesh, color)

func ball(parent: Node3D, pos: Vector3, radius: float, color: String, stretch: Vector3 = Vector3.ONE) -> MeshInstance3D:
    var mesh := SphereMesh.new()
    mesh.radial_segments = 12
    mesh.rings = 6
    mesh.radius = radius
    mesh.height = radius * 2.0
    var instance := _part(parent, pos, mesh, color)
    instance.scale = stretch
    return instance

func cone(parent: Node3D, pos: Vector3, radius: float, height: float, color: String) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.radial_segments = 16
    mesh.top_radius = 0.0
    mesh.bottom_radius = radius
    mesh.height = height
    return _part(parent, pos, mesh, color)

func world_pos(p: Vector2) -> Vector3:
    return Vector3((p.x - 480.0) / 100.0, 0, (p.y - 300.0) / 100.0)

func display_pos(p: Vector2) -> Vector3:
    return world_pos(p) * (BEDROOM_SCALE if room >= 0 and area > 0 else Vector3.ONE)

func _process(delta):
    weather_time += delta
    # At low frame rates a dash can otherwise jump a lamp or a gift.
    var steps := maxi(1, ceili(delta * 60))
    for step in steps:
        super._process(delta / steps)
    var cut := previous_area != Vector2i(room, area) or player.distance_to(previous_player) > 120.0
    _sync_view(delta, cut)

func _sync_view(delta: float, cut: bool):
    previous_area = Vector2i(room, area)
    previous_player = player
    village.visible = room < 0
    stage3d.visible = room >= 0
    if room < 0:
        _street_view(delta, cut)
        village.update_view(delta)
        room_key = ""
    else:
        camera.projection = Camera3D.PROJECTION_ORTHOGONAL
        camera.rotation_degrees = Vector3(-41, 0, 0)
        lighting.fog_enabled = false
        sun.light_color = Color("#fff0d9")
        sun.light_energy = 0.38
        var key := str(room, area, score, table_flipped[room], couch_messed[room],
            tree_messed[room], bedroom_messed[room], bed_messed[room], kid_dresser_messed[room])
        if key != room_key:
            room_key = key
            for child in stage3d.get_children():
                child.free()
            stage3d.scale = BEDROOM_SCALE if area > 0 else Vector3.ONE
            interiors.build(self)
        interiors.update_visibility(self)
        lighting.ambient_light_color = Color("#ffe4dd")
        camera.size = 6.6
        camera_target = Vector3(0, 0.35, 0.24)
        camera.position = camera_target + camera.basis.z * 13.0
    var speed := _place(hero3d, player, delta, cut)
    var facing := -0.12 if state == "intro" else atan2(last_dir.x, last_dir.y)
    hero3d.rotation.y = facing if cut else lerp_angle(hero3d.rotation.y, facing, 1 - exp(-22 * delta))
    hero3d.carry(score)
    hero3d.animate(delta, speed, Input.is_key_pressed(KEY_SHIFT), dash_time > 0, 0, false, false, inv > 0)
    if state == "intro":
        hero3d.head.rotation.y += 0.62
    for i in guards.size():
        var g = guards[i]
        var model = resident_models[i]
        model.visible = g.room == room and g.area == area
        if model.visible:
            var pace := _place(model, g.pos, delta, cut)
            model.rotation.y = PI * 0.5 - g.angle
            model.animate(delta, pace, false, false, g.alert, g.chasing, g.listen > 0, false)

func _street_view(delta: float, cut: bool):
    camera.projection = Camera3D.PROJECTION_PERSPECTIVE
    camera.fov = 32
    sun.light_color = Color("#ffdbb1")
    sun.light_energy = 0.48
    lighting.ambient_light_color = Color("#b7b1ff")
    lighting.background_color = Color("#ffe7ce")
    lighting.fog_enabled = true
    if state == "intro":
        # A live portrait in the street, framed to the left of the title.
        camera.rotation_degrees = Vector3(-11, 10, 0)
        camera_target = world_pos(player) + Vector3(0.71, 0.57, 0)
        camera.position = camera_target + camera.basis.z * 3.10
        return
    # Ease back as the taller landmarks come into view.
    var distance := INF
    for bell in Village.BELLS:
        distance = minf(distance, player.distance_to(bell))
    var vista := 1.0 - smoothstep(125, 535, distance)
    var aim := world_pos(player) + Vector3(0, 0.80, -1.42 - 0.35 * vista)
    if cut or not room_key.is_empty() or camera_target.distance_to(aim) > 3:
        camera_target = aim
    else:
        camera_target = camera_target.lerp(aim, 1 - exp(-10 * delta))
    camera.rotation_degrees = Vector3(-30, 0, 0)
    camera.position = camera_target + camera.basis.z * (11.9 + 0.90 * vista)

func _place(model: Node3D, at: Vector2, delta: float, cut: bool) -> float:
    var before := model.position
    model.position = display_pos(at)
    if cut or delta == 0 or state != "playing":
        return 0
    return before.distance_to(model.position) * 100.0 / delta

func _draw():
    if room < 0:
        for i in 95:
            var x := fposmod(i * 237.6 + sin(i + weather_time) * 12 + weather_time * 7, 960)
            var y := fposmod(i * i * 13.1 + weather_time * (17 + i % 31), 600)
            draw_circle(Vector2(x, y), 0.7 + i % 3 * 0.65, Color(1, 1, 1, 0.74), true, -1, true)
    if state == "intro":
        draw_intro()
        return
    for g in guards:
        if g.room == room and g.area == area:
            _awareness(g)
    if inv > 0.0:
        # Flash the outline at the feet, never the character's visibility.
        var point := camera.unproject_position(hero3d.position)
        draw_set_transform(point, 0.0, Vector2(1, 0.50 if room < 0 else 0.66))
        draw_arc(Vector2.ZERO, 30, 0, TAU, 48, Color("#198d9e"), 6, true)
        draw_arc(Vector2.ZERO, 30, 0, TAU, 48, Color("#93fff3"), 3 + sin(clock * 15), true)
        draw_set_transform(Vector2.ZERO)
    for particle in particles:
        if particle.room == room and particle.get("area", 0) == area:
            var dot := camera.unproject_position(display_pos(particle.pos) + Vector3(0, 0.65, 0))
            draw_circle(dot, 3, particle.color)
    draw_hud()
    var hint = prompt()
    if hint == "" and message_time > 0:
        hint = message
    if hint != "" and state == "playing":
        var width = ThemeDB.fallback_font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 44
        draw_style_box(panel, Rect2(480 - width/2, 542, width, 42))
        _center(480, 569, hint, 17)
    if state != "playing":
        draw_overlay()

func _awareness(g):
    var height := 0.81 if g.role == 1 else 1.05
    var head := camera.unproject_position(display_pos(g.pos) + Vector3.UP * height) + Vector2.UP * 18
    draw_circle(head, 14, Color("#172542"), true, -1, true)
    if g.chasing:
        draw_circle(head, 12, Color("#da3152"), true, -1, true)
        _center(head.x, head.y + 7, "!", 20)
    elif g.alert > 0.0:
        var progress := clampf(g.alert / CHASE_THRESHOLD, 0, 1)
        draw_circle(head, 10, Color("#536480"), false, 3, true)
        draw_arc(head, 10, -PI/2, -PI/2 + TAU * progress, 32, Color("#ffb52e"), 4, true)
    elif g.listen > 0.0:
        draw_circle(head, 11, Color("#80f6d8"), false, 2, true)
        _center(head.x, head.y + 6, "?", 17, Color("#80f6d8"))
    else:
        draw_circle(head, 10, Color("#c5ddf1"), false, 2, true)

func _center(x: float, baseline: float, words: String, size: int, color := Color("#fff3dc")):
    draw_string(ThemeDB.fallback_font, Vector2(x - 300, baseline), words, HORIZONTAL_ALIGNMENT_CENTER, 600, size, color)

func draw_hud():
    for i in max_lives:
        draw_heart(Vector2(20 + i*30, 17), i < lives)
    _gift_counter()
    for i in cleared.count(true):
        _heat_star(Vector2(925 - i*41, 35))
    if room >= 0:
        draw_style_box(panel, Rect2(380, 12, 200, 38))
        _center(480, 37, [HOUSE_NAMES[room], "Kids' Room", "Master Bedroom"][area], 17)
        return
    # Switch corners before a patrol or its awareness marker passes under the dial.
    var left_clear := true
    var right_clear := true
    for guard in guards:
        if guard.room != room:
            continue
        var foot := camera.unproject_position(display_pos(guard.pos))
        if Rect2(-50, 364, 296, 360).has_point(foot):
            left_clear = false
        if Rect2(714, 364, 296, 360).has_point(foot):
            right_clear = false
    if left_clear or right_clear:
        draw_set_transform(Vector2(112 if left_clear else 848, 488))
        _trail_map()
        draw_set_transform(Vector2.ZERO)

func _gift_counter():
    var ink := Color("#201933")
    var gold := Color("#ffdc69")
    for side in [-1, 1]:
        var loop := Vector2(32 + side*4, 53)
        draw_circle(loop, 5, ink, true, -1, true)
        draw_circle(loop, 3, gold, false, 2, true)
    draw_rect(Rect2(21, 55, 22, 20), ink)
    draw_rect(Rect2(23, 57, 18, 16), Color("#e12950"))
    draw_rect(Rect2(19, 54, 26, 9), ink)
    draw_rect(Rect2(21, 56, 22, 5), Color("#ff5360"))
    draw_rect(Rect2(30, 55, 4, 18), gold)
    var count := "%d / 9" % score
    draw_string_outline(ThemeDB.fallback_font, Vector2(54, 72), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 6, ink)
    label_at(Vector2(54, 72), count, 21, Color("#fff6db"))

func _heat_star(center: Vector2):
    var points := PackedVector2Array()
    var colors := PackedColorArray()
    for i in 10:
        var ray := Vector2.UP.rotated(i * TAU / 10)
        points.append(center + ray * (17 if i % 2 == 0 else 8.6))
        colors.append(Color("#fff58d").lerp(Color("#ff8b21"), (ray.y + 1) / 2))
    draw_polygon(points, colors)
    points.append(points[0])
    draw_polyline(points, Color("#3d2030"), 3, true)
    draw_line(center + Vector2(-3,-4), center + Vector2(-8,-3), Color.WHITE, 2, true)

func _map_point(p: Vector2) -> Vector2:
    # North stays up. Reserve space for the two labels at the map edges.
    var point := ((p - Village.BOUNDS.get_center()) * 0.041).limit_length(78)
    point.y = clampf(point.y, -39, 45)
    return point

func _compass_face():
    var brass := Color("#f9cd72")
    var ink := Color("#16223c")
    draw_circle(Vector2(0, 3), 98, Color("#16223c61"), true, -1, true)
    draw_circle(Vector2.ZERO, 97, ink, true, -1, true)
    draw_circle(Vector2.ZERO, 93, Color("#b3753e"), false, 5, true)
    draw_arc(Vector2.ZERO, 93, -PI, 0, 64, Color("#ffe3a2"), 5, true)
    draw_circle(Vector2.ZERO, 91, brass, false, 2, true)
    draw_circle(Vector2.ZERO, 79, Color("#203956"), true, -1, true)
    for i in 32:
        var direction := Vector2.UP.rotated(i * TAU / 32)
        if i % 8 == 0:
            var side := direction.orthogonal() * 5
            var tip := direction * 97
            var base := direction * 79
            draw_colored_polygon([base - side, tip, base], Color("#ff5360") if i == 0 else brass)
            draw_colored_polygon([base, tip, base + side], Color("#b42951") if i == 0 else Color("#bc8545"))
        else:
            draw_line(direction * 88, direction * (80 if i % 4 == 0 else 85), brass, 1.5, true)
    _center(0, -66, "N", 12, Color("#ffdc89"))
    _center(0, -48, village.district(player), 14)
    _center(0, 66, "Bells  %d / 3" % bells.count(true), 14, Color("#ffdb86"))

func _trail_map():
    _compass_face()
    var ink := Color("#10223d")
    var mint := Color("#63edd1")
    for trail in Village.TRAILS:
        var route := PackedVector2Array()
        for point in trail:
            route.append(_map_point(point))
        draw_polyline(route, Color("#89b7cd"), 2.5, true)
    for i in 3:
        var p := _map_point(Vector2(HOUSE_X[i], 205))
        draw_colored_polygon([p + Vector2(-4,4), p + Vector2(-4,-1), p + Vector2(0,-5),
            p + Vector2(4,-1), p + Vector2(4,4)], mint if cleared[i] else Color("#fff4d4"))
        var bell := _map_point(Village.BELLS[i])
        draw_circle(bell, 6, ink, true, -1, true)
        draw_circle(bell, 4, mint if bells[i] else Color("#ffce67"), true, -1, true)
    var exit := _map_point(Village.SLEIGH)
    draw_circle(exit, 6, ink, true, -1, true)
    draw_circle(exit, 4.5, Color("#ff5472"), true, -1, true)
    var here := _map_point(player)
    var wing := last_dir.orthogonal() * 5
    draw_circle(here, 7, ink, true, -1, true)
    draw_colored_polygon([here + last_dir * 7, here - last_dir * 4 + wing,
        here - last_dir, here - last_dir * 4 - wing], mint)

func draw_intro():
    var cx := 701.0
    draw_style_box(panel, Rect2(478, 74, 446, 449))
    _center(cx, 124, "•   L A N T E R N F O L K   V I L L A G E   •", 15, Color("#9dedcf"))
    _center(cx+2, 203, "YULE HEIST", 60, Color("#a33737"))
    _center(cx, 198, "YULE HEIST", 60, Color("#ffdc77"))
    _center(cx, 239, "Steal 3 presents. Escape at the red sleigh.", 18)
    _center(cx, 265, "Clear a house for a trick, or risk all 9 gifts.", 17)
    draw_line(Vector2(518,288), Vector2(884,288), Color("#617283"), 1.5)
    var controls := [["WASD / Arrows", "Move"], ["Shift", "Sneak"], ["Space", "Dash"],
        ["E", "Enter, exit or escape"], ["F", "Mischief or ring bell"], ["R", "Restart"], ["Esc / F11", "Fullscreen"]]
    for i in controls.size():
        var p := Vector2(524 if i < 4 else 732, 320 + (i%4) * 32)
        label_at(p, controls[i][0], 14, Color("#ffd57c"))
        var offset := ThemeDB.fallback_font.get_string_size(controls[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
        label_at(p + Vector2(offset + 10, 0), controls[i][1], 14)
    draw_line(Vector2(518,437), Vector2(884,437), Color("#617283"), 1.5)
    _center(cx, 490 + sin(weather_time * 3) * 2.0, "ENTER    •    Start heist", 24, Color("#ffdc77"))
