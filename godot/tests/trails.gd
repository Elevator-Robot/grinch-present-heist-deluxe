# Run with godot --headless --path godot --script res://tests/trails.gd
extends "res://tests/heist.gd"

func suite():
    game = load("res://game3d.tscn").instantiate()
    root.add_child(game)
    seed(1225)
    tap(KEY_ENTER)
    var empty: Vector3 = game.hero3d.sack.scale
    check(playthrough() == true, "playthrough completed")
    check(game.hero3d.sack.scale.x > empty.x, "fuller sack after three gifts")
    tap(KEY_R)
    step()
    check(game.hero3d.sack.scale.is_equal_approx(empty), "restart empties the sack")
    check(alignment() == true, "scenery matches footsteps")
    check(explore() == true, "trail loop completed")
    print("Trails: %d checks, %d failures" % [checks, failures])
    return failures == 0

# Drive movement through input, including the turns around the sofa, table
# and snowman. Never teleport, silence a guard or directly change progress.
func walk_to(goal: Vector2):
    var held := []
    for frame in 360:
        var offset: Vector2 = goal - game.player
        var keys := []
        if absf(offset.x) > 2:
            keys.append(KEY_RIGHT if offset.x > 0 else KEY_LEFT)
        if absf(offset.y) > 2:
            keys.append(KEY_DOWN if offset.y > 0 else KEY_UP)
        for code in held:
            if not keys.has(code):
                key(code, false)
        if keys.is_empty():
            return true
        for code in keys:
            if not held.has(code):
                key(code, true)
        held = keys
        game._process(1.0 / 30.0)
        if game.state != "playing":
            break
    for code in held:
        key(code, false)
    return false

func playthrough():
    check(walk_to(Vector2(480, 330)), "walk to front door")
    tap(KEY_E)
    key(KEY_SHIFT, true)
    check(walk_to(Vector2(285, 490)) and walk_to(Vector2(275, 275)), "round the furniture")
    walk_to(Vector2(77, 280))
    check(game.state == "reveal" and game.score == 3, "collect all three gifts on foot")
    tap(KEY_ENTER)
    tap(KEY_1)
    game._process(0.37)
    for point in [Vector2(268, 300), Vector2(286, 497), Vector2(480, 515)]:
        check(walk_to(point), "return to the exit via %s" % point)
    tap(KEY_E)
    for point in [Vector2(720, 460), Vector2(746, 559), Vector2(920, 553)]:
        check(walk_to(point), "sneak to the sleigh via %s" % point)
    key(KEY_SHIFT, false)
    tap(KEY_E)
    return game.state == "won" and game.lives == 3

func alignment():
    var village = game.village
    for i in 3:
        var center := Vector2(game.HOUSE_X[i], 205)
        check(village.houses[i].position.is_equal_approx(game.world_pos(center)), "cottage on plot")
        for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
            var edge: Vector2 = center + dir * (100 if dir.x else 80)
            check(game.blocked(edge) and not game.blocked(edge + dir * 15), "wall at %s" % edge)
    var plots = village.streets.plots
    check(plots.size() >= 40, "town blocks loaded")
    for i in plots.size():
        var plot: Rect2 = plots[i]
        var shop = village.get_node("Shop%d" % (i+1))
        var footprint: AABB = shop.transform * AABB(Vector3(-1,0,-0.75), Vector3(2,1,1.5))
        var base := Rect2(Vector2(footprint.position.x, footprint.position.z) * 100 + Vector2(480,300),
            Vector2(footprint.size.x, footprint.size.z) * 100)
        # Allow subpixel round-off when converting world units back to pixels.
        var matches := plot.position.distance_to(base.position) < 0.001 and plot.size.distance_to(base.size) < 0.001
        check(matches and game.blocked(plot.get_center()), "shop %d on solid plot" % i)
        for j in i:
            if plot.intersects(plots[j]):
                push_error("Overlapping storefronts %d and %d" % [i,j])
                return false
    for trail in village.TRAILS:
        for i in range(1, trail.size()):
            var a: Vector2 = trail[i-1]
            var b: Vector2 = trail[i]
            var steps := ceili(a.distance_to(b) / 5)
            for j in steps+1:
                var foot := a.lerp(b, float(j)/steps)
                if game.blocked(foot):
                    push_error("Trail blocked at %s" % foot)
                    return false
    game.player = Vector2(1600, 1000)
    check(game.prompt() == "" and not game.at_escape(), "southeast is not a remote exit")
    tap(KEY_R)
    return true

func explore():
    key(KEY_SHIFT, true)
    # North alley to the ridge, then west around the fair and across the
    # southern hollow. Check the real camera follows past all old bounds.
    for p in [Vector2(340, 445), Vector2(340, 95), Vector2(220, -160), Vector2(480, -490),
            Vector2(20, -570), Vector2(-455, -415), Vector2(-900, -110), Vector2(-1150, 85),
            Vector2(-1120, 390), Vector2(-715, 440), Vector2(-560, 855), Vector2(5, 1120),
            Vector2(480, 1030), Vector2(1010, 1140), Vector2(1490, 910), Vector2(1675, 440)]:
        var start: Vector2 = game.player
        var steps := ceili(start.distance_to(p) / 40)
        for i in steps:
            if not walk_to(start.lerp(p, float(i+1)/steps)):
                push_error("Stopped at %s on way to %s" % [game.player, p])
                return false
        var pixel = game.camera.unproject_position(game.hero3d.global_position)
        check(Rect2(200, 100, 560, 405).has_point(pixel), "camera follows at %s" % p)
        if "Ring bell" in game.prompt():
            tap(KEY_SPACE)
            check(game.dash_cd > 0, "dash spent")
            tap(KEY_F)
            check(game.dash_cd == 0 and "Ring bell" not in game.prompt(), "single-use recharge")
    key(KEY_SHIFT, false)
    check(game.bells.count(true) == 3 and game.score == 0, "all bells independent of presents")
    tap(KEY_R)
    return game.bells.count(true) == 0 and game.player == Vector2(480, 500)
