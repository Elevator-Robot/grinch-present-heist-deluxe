extends "res://main.gd"
# A parallel 3D presentation over the original game simulation.
var viewport3d: SubViewport
var stage3d: Node3D
var people3d: Node3D
var hero3d: Node3D
var resident_models: Array = []
var stage_key = ""
func _ready():
    outdoor_extras_enabled = false
    super._ready()
    var container = SubViewportContainer.new()
    container.size = Vector2(960, 600)
    container.stretch = true
    container.mouse_filter = Control.MOUSE_FILTER_IGNORE
    container.show_behind_parent = true
    add_child(container)
    viewport3d = SubViewport.new()
    viewport3d.size = Vector2i(960, 600)
    viewport3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    container.add_child(viewport3d)
    var world = Node3D.new()
    viewport3d.add_child(world)
    var env = WorldEnvironment.new()
    var sky = Environment.new()
    sky.background_mode = Environment.BG_COLOR
    sky.background_color = Color("#a8c9d9")
    sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    sky.ambient_light_color = Color("#d8e6ed")
    sky.ambient_light_energy = 0.35
    env.environment = sky
    world.add_child(env)
    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -25, 0)
    sun.light_energy = 0.55
    sun.shadow_enabled = true
    world.add_child(sun)
    var camera = Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = 7.2
    camera.position = Vector3(0, 8, 10)
    world.add_child(camera)
    camera.look_at(Vector3(0, 0, 0), Vector3.UP)
    camera.current = true
    stage3d = Node3D.new()
    world.add_child(stage3d)
    people3d = Node3D.new()
    world.add_child(people3d)
    hero3d = make_person(true, 0)
    people3d.add_child(hero3d)
    for i in range(guards.size()):
        var model = make_person(false, guards[i].role)
        resident_models.append(model)
        people3d.add_child(model)
    rebuild_stage()
func mat(hex: String) -> StandardMaterial3D:
    var m = StandardMaterial3D.new()
    m.albedo_color = Color(hex)
    m.roughness = 0.9
    return m
func box(parent: Node3D, pos: Vector3, dims: Vector3, color: String) -> MeshInstance3D:
    var instance = MeshInstance3D.new()
    var mesh = BoxMesh.new()
    mesh.size = dims
    instance.mesh = mesh
    instance.material_override = mat(color)
    parent.add_child(instance)
    instance.position = pos
    return instance
func ball(parent: Node3D, pos: Vector3, radius: float, color: String, stretch: Vector3 = Vector3.ONE) -> MeshInstance3D:
    var instance = MeshInstance3D.new()
    var mesh = SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    instance.mesh = mesh
    instance.material_override = mat(color)
    parent.add_child(instance)
    instance.position = pos
    instance.scale = stretch
    return instance
func cone(parent: Node3D, pos: Vector3, radius: float, height: float, color: String) -> MeshInstance3D:
    var instance = MeshInstance3D.new()
    var mesh = CylinderMesh.new()
    mesh.top_radius = 0.0
    mesh.bottom_radius = radius
    mesh.height = height
    instance.mesh = mesh
    instance.material_override = mat(color)
    parent.add_child(instance)
    instance.position = pos
    return instance
func world_pos(p: Vector2) -> Vector3:
    return Vector3((p.x - 480.0) / 100.0, 0, (p.y - 300.0) / 100.0)
func display_pos(p: Vector2) -> Vector3:
    var v = world_pos(p)
    if room >= 0 and area > 0:
        v.x *= 0.65
        v.z *= 0.65
    return v
func make_person(is_hero: bool, role: int) -> Node3D:
    var person = Node3D.new()
    var skin = "#8ec872" if is_hero else "#eab594"
    var coat = "#b83445" if is_hero else ["#bd665d", "#5473a0", "#8e6a9d"][role]
    var dark = "#363341"
    var cream = "#f7f2dd"
    # Rounded coat and head give the characters a soft, toy-like silhouette.
    ball(person, Vector3(0, 0.34, 0), 0.17, coat, Vector3(1, 1.3, 0.8))
    ball(person, Vector3(0, 0.61, 0), 0.16, skin, Vector3(1, 1, 0.9))
    for side in [-1, 1]:
        ball(person, Vector3(side * 0.15, 0.60, 0), 0.04, skin)
        ball(person, Vector3(side * 0.055, 0.62, 0.139), 0.030, "#f4e4a0" if is_hero else cream, Vector3(0.75, 1, 0.44))
        ball(person, Vector3(side * 0.055, 0.62, 0.154), 0.014, dark)
        var brow = box(person, Vector3(side * 0.055, 0.665, 0.140), Vector3(0.062, 0.012, 0.018), "#426447" if is_hero else "#6b493d")
        brow.rotation.z = side * 0.18 if is_hero else -side * 0.08
        var leg = Node3D.new()
        leg.name = "LeftLeg" if side == -1 else "RightLeg"
        person.add_child(leg)
        leg.position = Vector3(side * 0.09, 0.23, 0)
        box(leg, Vector3(0, -0.085, 0), Vector3(0.105, 0.17, 0.12), dark)
        ball(leg, Vector3(0, -0.18, 0.035), 0.07, "#292b35", Vector3(0.85, 0.55, 1.2))
        var arm = Node3D.new()
        arm.name = "LeftArm" if side == -1 else "RightArm"
        person.add_child(arm)
        arm.position = Vector3(side * 0.18, 0.43, 0)
        ball(arm, Vector3(side * 0.025, -0.065, 0), 0.065, coat, Vector3(1, 1.55, 1))
        if is_hero:
            ball(arm, Vector3(side * 0.025, -0.14, 0), 0.063, cream, Vector3(1, 0.4, 1))
        ball(arm, Vector3(side * 0.025, -0.17, 0), 0.052, skin)
    ball(person, Vector3(0, 0.575, 0.15), 0.030, skin)
    if is_hero:
        # Santa disguise: fur trim, buckle and a crooked cap.
        ball(person, Vector3(0, 0.46, 0), 0.17, cream, Vector3(1, 0.18, 0.8))
        box(person, Vector3(0, 0.31, 0.135), Vector3(0.31, 0.055, 0.035), "#39323a")
        box(person, Vector3(0, 0.31, 0.158), Vector3(0.072, 0.068, 0.018), "#dfb75e")
        box(person, Vector3(0, 0.31, 0.169), Vector3(0.038, 0.035, 0.008), "#39323a")
        ball(person, Vector3(0, 0.22, 0), 0.168, cream, Vector3(1, 0.14, 0.8))
        ball(person, Vector3(0, 0.73, 0), 0.16, cream, Vector3(1.05, 0.18, 0.94))
        var cap = cone(person, Vector3(0.015, 0.84, 0), 0.15, 0.23, "#b83445")
        cap.rotation.z = -0.20
        ball(person, Vector3(0.045, 0.96, 0), 0.045, cream)
    else:
        var hair = ["#4a3941", "#735443", "#594149"][role]
        ball(person, Vector3(0, 0.715, -0.035), 0.16, hair, Vector3(1, 0.48, 0.9))
        ball(person, Vector3(-0.10, 0.68, -0.07), 0.09, hair, Vector3(0.7, 1.2, 0.7))
        ball(person, Vector3(0, 0.46, 0), 0.16, "#eddbb4", Vector3(1.05, 0.16, 0.85))
        box(person, Vector3(0.08, 0.39, 0.12), Vector3(0.065, 0.14, 0.035), "#eddbb4")
        for y in [0.29, 0.36]:
            ball(person, Vector3(-0.03, y, 0.14), 0.015, "#f3d38b")
    if not is_hero and role == 1:
        person.scale = Vector3.ONE * 0.8
    return person
var car_model: Node3D
var boat_model: Node3D
func pine(parent: Node3D, p: Vector2, s: float = 1.0):
    var tree = Node3D.new()
    parent.add_child(tree)
    tree.position = world_pos(p)
    if room < 0 and pines_shaken[0 if p.x < 480 else 1]:
        tree.rotation.z = 0.16
    if room >= 0 and area == 0 and tree_messed[room]:
        tree.rotation.z = -0.18
    tree.scale = Vector3.ONE * s
    box(tree, Vector3(0, 0.23, 0), Vector3(0.18, 0.46, 0.18), "#745044")
    cone(tree, Vector3(0, 0.64, 0), 0.54, 0.85, "#315e4d")
    cone(tree, Vector3(0, 1.04, 0), 0.43, 0.75, "#3d765b")
    cone(tree, Vector3(0, 1.38, 0), 0.30, 0.65, "#4c8464")
    cone(tree, Vector3(0, 1.55, 0), 0.18, 0.28, "#bed6d7")
func house(x: float, index: int):
    var h = Node3D.new()
    stage3d.add_child(h)
    h.position = Vector3((x - 480) / 100, 0, -1.05)
    var colors = ["#d5a36c", "#d2a778", "#c99171"]
    box(h, Vector3(0, 0.75, 0), Vector3(1.65, 1.50, 1.5), colors[index])
    # Fine siding and trim add scale without changing the playable footprint.
    var seams = ["#bf8959", "#b98d60", "#b47d69"]
    for row in range(8):
        box(h, Vector3(0, 0.17 + row * 0.16, 0.755), Vector3(1.61, 0.012, 0.012), seams[index])
    for side in [-1, 1]:
        box(h, Vector3(side * 0.79, 0.68, 0.76), Vector3(0.045, 1.30, 0.02), "#e5bc90")
    box(h, Vector3(0, 0.09, 0.76), Vector3(1.64, 0.12, 0.03), "#956e58")
    var roof_l = box(h, Vector3(-0.42, 1.64, 0), Vector3(1.03, 0.16, 1.78), "#9bbac5")
    roof_l.rotation.z = deg_to_rad(26)
    var roof_r = box(h, Vector3(0.42, 1.64, 0), Vector3(1.03, 0.16, 1.78), "#9bbac5")
    roof_r.rotation.z = deg_to_rad(-26)
    box(h, Vector3(0, 0.45, 0.76), Vector3(0.42, 0.90, 0.06), "#704b3d")
    for y in [0.26, 0.61]:
        box(h, Vector3(0, y, 0.797), Vector3(0.27, 0.22, 0.012), "#86594a")
    ball(h, Vector3(0.14, 0.44, 0.81), 0.025, "#f5d878")
    for side in [-1, 1]:
        box(h, Vector3(side * 0.53, 0.76, 0.76), Vector3(0.35, 0.36, 0.06), "#704b3d")
        box(h, Vector3(side * 0.53, 0.76, 0.80), Vector3(0.27, 0.28, 0.02), "#f6d985")
        box(h, Vector3(side * 0.53, 0.76, 0.82), Vector3(0.035, 0.29, 0.02), "#79533e")
        box(h, Vector3(side * 0.53, 0.76, 0.83), Vector3(0.27, 0.025, 0.02), "#79533e")
        box(h, Vector3(side * 0.53, 0.56, 0.82), Vector3(0.39, 0.045, 0.10), "#e7c5a1")
func present(p: Vector2, color: String):
    var root = Node3D.new()
    stage3d.add_child(root)
    root.position = world_pos(p)
    box(root, Vector3(0, 0.17, 0), Vector3(0.34, 0.34, 0.34), color)
    box(root, Vector3(0, 0.35, 0), Vector3(0.37, 0.055, 0.37), color)
    box(root, Vector3(0, 0.20, 0), Vector3(0.06, 0.36, 0.38), "#f9e6a9")
    box(root, Vector3(0, 0.38, 0), Vector3(0.38, 0.04, 0.06), "#f9e6a9")
func rebuild_stage():
    for c in stage3d.get_children():
        c.free()
    stage3d.scale = Vector3(0.65, 1, 0.65) if room >= 0 and area > 0 else Vector3.ONE
    car_model = null
    boat_model = null
    stage_key = str(room, ":", area, ":", gifts, ":", snowman_down, bench_flipped, lamps_down, table_flipped, couch_messed, tree_messed, pines_shaken, bedroom_messed, bed_messed, kid_dresser_messed)
    if room < 0:
        build_village()
    else:
        build_interior()
    decorate_stage()
func build_village():
    box(stage3d, Vector3(0, -0.12, 0), Vector3(24, 0.24, 24), "#afc6cf")
    for i in range(3):
        house(HOUSE_X[i], i)
    pine(stage3d, Vector2(65, 300), 0.9)
    pine(stage3d, Vector2(895, 300), 0.9)
    for i in range(2):
        var lamp = Node3D.new()
        stage3d.add_child(lamp)
        lamp.position = world_pos(Vector2([89, 871][i], 383))
        if lamps_down[i]:
            lamp.rotation.z = 1.4
        box(lamp, Vector3(0, 0.35, 0), Vector3(0.08, 0.7, 0.08), "#343c49")
        box(lamp, Vector3(0, 0.75, 0), Vector3(0.22, 0.22, 0.22), "#f8d680")
        cone(lamp, Vector3(0, 0.93, 0), 0.18, 0.16, "#44434a")
    var snowman = Node3D.new()
    stage3d.add_child(snowman)
    snowman.position = world_pos(Vector2(849, 510))
    if snowman_down:
        snowman.rotation.z = 1.5
    ball(snowman, Vector3(0, 0.24, 0), 0.26, "#c7d9de")
    ball(snowman, Vector3(0, 0.58, 0), 0.18, "#c7d9de")
    box(snowman, Vector3(0, 0.78, 0), Vector3(0.27, 0.07, 0.27), "#35394b")
    box(snowman, Vector3(0, 0.87, 0), Vector3(0.18, 0.16, 0.18), "#35394b")
    ball(snowman, Vector3(0, 0.58, 0.18), 0.04, "#de844d")
func build_interior():
    box(stage3d, Vector3(0, -0.10, 0.45), Vector3(9.6, 0.20, 5.1), "#c89b6a")
    box(stage3d, Vector3(0, 0.7, -2.1), Vector3(9.6, 1.4, 0.12), "#795b62" if area > 0 else "#8a645f")
    box(stage3d, Vector3(0, 0.02, 2.55), Vector3(1.0, 0.04, 0.5), "#a83f46")
    if area == 0:
        for i in range(2):
            var x = [-1.2, 2.4][i]
            box(stage3d, Vector3(x, 0.62, -2.00), Vector3(0.68, 1.24, 0.08), "#654a46")
            box(stage3d, Vector3(x, 0.66, -1.94), Vector3(0.48, 0.86, 0.05), "#609e9d" if i == 0 else "#a785ad")
            ball(stage3d, Vector3(x + 0.20, 0.50, -1.90), 0.035, "#f4d68b")
        box(stage3d, Vector3(0, 0.025, 0.10), Vector3(3.60, 0.05, 1.80), "#b94750")
        var sofa = Node3D.new()
        stage3d.add_child(sofa)
        sofa.position = world_pos(Vector2(480, 315))
        if couch_messed[room]:
            sofa.rotation.y = 0.16
        # Keep the visible furniture within the original collision footprint.
        box(sofa, Vector3(0, 0.25, 0), Vector3(2.20, 0.34, 0.32), "#6a9867")
        box(sofa, Vector3(0, 0.49, -0.11), Vector3(2.20, 0.30, 0.10), "#517b55")
        for x in [-0.99, 0.99]:
            box(sofa, Vector3(x, 0.38, 0), Vector3(0.18, 0.22, 0.32), "#587f59")
        for x in [-0.59, 0.0, 0.59]:
            box(sofa, Vector3(x, 0.435, 0.025), Vector3(0.56, 0.035, 0.24), "#80a978")
        var table = Node3D.new()
        stage3d.add_child(table)
        table.position = world_pos(Vector2(145, 400))
        if table_flipped[room]:
            table.rotation.z = 1.4
        box(table, Vector3(0, 0.42, 0), Vector3(1.05, 0.12, 0.22), "#aa7952")
        for x in [-0.46, 0.46]:
            for z in [-0.06, 0.06]:
                box(table, Vector3(x, 0.21, z), Vector3(0.10, 0.42, 0.10), "#76513f")
        pine(stage3d, Vector2(125, 235), 0.85)
        for gift in gifts:
            if gift.room == room and not gift.taken:
                present(gift.pos, ["#d84d5a", "#498b72", "#cfad53"][gift.kind - 1])
    else:
        box(stage3d, Vector3(0, 0.025, 0.35), Vector3(4.10, 0.05, 1.80), "#8e7091" if area == 2 else "#76a6ae")
        var bed = Node3D.new()
        stage3d.add_child(bed)
        bed.position = world_pos(Vector2(193, 280))
        box(bed, Vector3(0, 0.25, 0), Vector3(1.90, 0.35, 1.40), "#604b48")
        box(bed, Vector3(0, 0.47, 0.05), Vector3(1.70, 0.15, 1.20), "#b09aba" if area == 2 else "#8db8c5")
        box(bed, Vector3(0, 0.58, -0.39), Vector3(1.55, 0.10, 0.32), "#f7f0df")
        if bed_messed[room][area - 1]:
            var blanket = box(bed, Vector3(0.35, 0.60, 0.38), Vector3(0.55, 0.12, 0.35), "#e5d7c4")
            blanket.rotation.y = 0.5
        var dresser = Node3D.new()
        stage3d.add_child(dresser)
        dresser.position = world_pos(Vector2(800, 267))
        box(dresser, Vector3(0, 0.42, 0), Vector3(1.4, 0.84, 0.75), "#886351")
        for i in range(3):
            var pulled = 0.12 if bedroom_messed[room][area - 1] or (area == 1 and kid_dresser_messed[room]) else 0.0
            box(dresser, Vector3(0, 0.20 + i * 0.22, 0.39 + pulled), Vector3(1.22, 0.17, 0.10), "#c69a6e")
            ball(dresser, Vector3(0, 0.20 + i * 0.22, 0.46 + pulled), 0.035, "#f4d285")
func _process(delta):
    super._process(delta)
    if stage3d == null:
        return
    var key = str(room, ":", area, ":", gifts, ":", snowman_down, bench_flipped, lamps_down, table_flipped, couch_messed, tree_messed, pines_shaken, bedroom_messed, bed_messed, kid_dresser_messed)
    if key != stage_key:
        rebuild_stage()
    hero3d.position = display_pos(player)
    hero3d.rotation.y = atan2(last_dir.x, last_dir.y)
    hero3d.scale.y = 0.8 if Input.is_key_pressed(KEY_SHIFT) else 1.0
    hero3d.visible = not car_driving and not boat_riding and not (inv > 0.0 and int(clock * 10.0) % 2 == 0)
    var moving = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT)
    animate_person(hero3d, moving and state == "playing")
    for i in range(mini(guards.size(), resident_models.size())):
        var g = guards[i]
        var model = resident_models[i]
        model.visible = g.room == room and g.area == area
        model.position = display_pos(g.pos)
        model.rotation.y = PI * 0.5 - g.angle
        animate_person(model, (g.chasing or (g.idle <= 0.0 and g.alert <= 0.0)) and state == "playing")
    if car_model != null:
        car_model.position = world_pos(car_pos)
        car_model.rotation.y = -car_angle
        car_model.get_node("Driver").visible = car_driving
    if boat_model != null:
        boat_model.position = world_pos(boat_pos)
        boat_model.rotation.y = -boat_angle
        boat_model.get_node("Driver").visible = boat_riding
func animate_person(model: Node3D, moving: bool):
    var swing = sin(clock * 10.0) * 0.45 if moving else 0.0
    model.get_node("LeftLeg").rotation.x = swing
    model.get_node("RightLeg").rotation.x = -swing
    model.get_node("LeftArm").rotation.x = -swing * 0.6
    model.get_node("RightArm").rotation.x = swing * 0.6
func _draw():
    if viewport3d != null and viewport3d.get_camera_3d() != null:
        var camera = viewport3d.get_camera_3d()
        for g in guards:
            if g.room == room and g.area == area and g.alert > 0.0 and not g.chasing:
                var point = camera.unproject_position(display_pos(g.pos) + Vector3(0, 1.05, 0))
                draw_circle(point, 10, Color("#30343d"))
                draw_arc(point, 8, -PI / 2.0, -PI / 2.0 + TAU * clampf(g.alert / 0.6, 0.0, 1.0), 24, Color("#f4ad53"), 3.0, true)
    if viewport3d != null and viewport3d.get_camera_3d() != null:
        var camera = viewport3d.get_camera_3d()
        for g in guards:
            if g.room == room and g.area == area and g.listen > 0.0 and not g.chasing:
                var center = camera.unproject_position(display_pos(g.pos) + Vector3(0, 0.03, 0))
                draw_arc(center, 22, 0, TAU, 32, Color(0.43, 0.9, 0.82, 0.7), 2.0)
        for particle in particles:
            if particle.room == room and particle.get("area", 0) == area:
                var dot = camera.unproject_position(display_pos(particle.pos) + Vector3(0, 0.65, 0))
                draw_circle(dot, 3, particle.color)
    draw_hud()
    var hint = prompt()
    if message_time > 0.0:
        hint = message
    if hint != "":
        draw_rect(Rect2(220, 548, 520, 38), Color(0.05, 0.11, 0.16, 0.88))
        label_at(Vector2(240, 574), hint, 18)
    if state != "playing":
        draw_overlay()
func decorate_stage():
    if room < 0:
        for i in range(3):
            var x = (HOUSE_X[i] - 480.0) / 100.0
            box(stage3d, Vector3(x, 0.006, 0.30), Vector3(0.85, 0.012, 0.65), "#c5d9d7")
            box(stage3d, Vector3(x + 0.48, 1.73, -1.30), Vector3(0.23, 0.82, 0.23), "#805f53")
            box(stage3d, Vector3(x + 0.48, 2.16, -1.30), Vector3(0.31, 0.08, 0.31), "#ecf4ed")
        for x in [-5.5, -4.2, -2.9, -1.6, -0.3, 1.0, 2.3, 3.6, 4.9]:
            box(stage3d, Vector3(x, 0.26, -3.25), Vector3(0.09, 0.52, 0.09), "#8c6953")
        box(stage3d, Vector3(0, 0.30, -3.25), Vector3(11.2, 0.08, 0.08), "#a87b5b")
    else:
        box(stage3d, Vector3(0, -0.23, 0), Vector3(24, 0.15, 24), "#604b50")
        for i in range(17):
            var z = -2.0 + i * 0.30
            box(stage3d, Vector3(0, 0.005, z), Vector3(9.6, 0.01, 0.015), "#ad815d")
        box(stage3d, Vector3(0, 0.10, -1.99), Vector3(9.6, 0.20, 0.06), "#604b48")
        for x in [-4.0, 4.0]:
            box(stage3d, Vector3(x, 0.85, -2.0), Vector3(0.60, 0.46, 0.06), "#604b48")
            box(stage3d, Vector3(x, 0.85, -1.95), Vector3(0.48, 0.34, 0.03), "#dfc49d")
        if area == 0 and not tree_messed[room]:
            var origin = world_pos(Vector2(125, 235))
            var colors = ["#f7d76f", "#e7666a", "#85cad2", "#e6bacb"]
            for level in range(3):
                var y = 0.48 + level * 0.28
                var r = 0.38 - level * 0.09
                for i in range(7):
                    var a = TAU * (i / 7.0) + level * 0.3
                    ball(stage3d, origin + Vector3(cos(a) * r, y, sin(a) * r), 0.045, colors[(i + level + room) % colors.size()])
            ball(stage3d, origin + Vector3(0, 1.57, 0), 0.09, "#f6d663")
        if area == 1:
            var toy_spots = [Vector2(680, 420), Vector2(708, 432), Vector2(730, 420)]
            if bedroom_messed[room][0]:
                toy_spots = [Vector2(600, 480), Vector2(730, 430), Vector2(790, 470)]
            for i in range(3):
                var at = world_pos(toy_spots[i]) + Vector3(0, 0.12, 0)
                box(stage3d, at, Vector3(0.21, 0.24, 0.21), ["#d66a6d", "#77a9ba", "#eac66d"][i])
