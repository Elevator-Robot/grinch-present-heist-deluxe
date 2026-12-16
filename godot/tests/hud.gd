# Requires a display. Run godot --windowed --path godot --script res://tests/hud.gd
extends SceneTree

var game
var checks := 0
var failures := 0


func _initialize():
	_run.call_deferred()


func _run():
	if DisplayServer.get_name() == "headless":
		push_error("HUD checks need a rendering display.")
		quit(1)
		return
	var passed = await suite()
	quit(0 if passed == true else 1)


func capture() -> Image:
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func same(a: Image, b: Image, rect: Rect2i) -> bool:
	return a.get_region(rect).get_data() == b.get_region(rect).get_data()


func check(condition: bool, message: String):
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func suite():
	root.size = Vector2i(960, 600)
	game = load("res://game3d.tscn").instantiate()
	root.add_child(game)
	# Freeze the real HUD against a plain background. Indoors there is no snowfall.
	game.set_process(false)
	game.viewport3d.disable_3d = true
	game.viewport3d.get_parent().hide()
	game.state = "playing"
	game.room = 0
	game.guards.clear()
	game.message_time = 0
	game.hide()
	var empty := await capture()
	game.show()
	var base := await capture()
	check(base.get_size() == Vector2i(960, 600), "unexpected HUD resolution")
	check(same(empty, base, Rect2i(0, 0, 17, 90)), "left HUD margin should be empty")
	check(same(empty, base, Rect2i(15, 78, 135, 12)), "no panel beneath gift counter")
	check(same(empty, base, Rect2i(112, 16, 20, 58)), "no panel beside the icons")
	check(same(empty, base, Rect2i(770, 0, 190, 100)), "zero heat should leave top right empty")

	game.dash_cd = 3.5
	var cooldown := await capture()
	check(base.get_data() == cooldown.get_data(), "dash cooldown should not affect the HUD")
	game.lives -= 1
	game.score = 3
	var changed := await capture()
	check(not same(base, changed, Rect2i(17, 15, 133, 32)), "lost heart must be visible")
	check(not same(base, changed, Rect2i(53, 48, 67, 30)), "gift count must change")

	# Clear houses out of order. Stars fill from the right by total heat.
	for house in [2, 0, 1]:
		game.cleared[house] = true
		var heat = game.cleared.count(true)
		var frame := await capture()
		for i in 4:
			var slot := Rect2i(905 - 41 * i, 15, 40, 40)
			check(same(empty, frame, slot) == (i >= heat), "star slot %d at heat %d" % [i, heat])
	# Turn a stationary resident. Only the awareness state should affect the overlay.
	var npc = game.make_guard(0, [Vector2(400, 420)], 65.0)
	game.guards.append(npc)
	game._sync_view(0.0, true)
	var idle := await capture()
	npc.angle = PI
	var turned := await capture()
	check(idle.get_data() == turned.get_data(), "no directional ground cone")
	npc.listen = 1.0
	var listen := await capture()
	npc.alert = 0.3
	var suspicious := await capture()
	npc.chasing = true
	var pursuit := await capture()
	var marks := {}
	for screen in [idle, listen, suspicious, pursuit]:
		marks[hash(screen.get_region(Rect2i(360, 190, 85, 170)).get_data())] = true
	check(marks.size() == 4, "distinct unaware, listening, suspicious and pursuing circles")

	game.guards.clear()
	game.room = -1
	var village := await capture()
	game.bells[0] = true
	var bell := await capture()
	check(not same(village, bell, Rect2i(69, 536, 94, 22)), "bell progress on compass")
	game.last_dir = Vector2.RIGHT
	var turned_player := await capture()
	check(not same(bell, turned_player, Rect2i(95, 481, 34, 34)), "compass tracks player facing")
	print("HUD: %d checks, %d failures" % [checks, failures])
	return failures == 0
