extends RefCounted
## Setbacks and heights step along each block. The streets, alleys and
## approaches to all three doors stay open, even during a pursuit.
var shops := preload("res://shops.gd").new()
var plots: Array[Rect2] = []

func build(v):
    # Continue Lantern Lane out to the fair and the mill.
    _row(v, -265, 160, 2, 4, 222)
    _row(v, 990, 167, 3, 1, 222)
    # The cross street behind the targets breaks twice for the ridge trails.
    _row(v, -715, -55, 5, 8, 201)
    _row(v, 480, -30, 1, 14, 168)
    _row(v, 892, -65, 4, 14, 212)
    # High roofs along the far side of the ridge and the fairground.
    _row(v, -1220, -656, 5, 20, 204)
    _row(v, -505, -877, 4, 25, 230)
    _row(v, 704, -844, 5, 21, 236)
    _row(v, 1856, -587, 2, 8, 252)
    _row(v, 2155, -110, 3, 27, 203, true)
    # Shorter roofs near the south path leave the escape visible.
    _row(v, -1175, 785, 3, 7, 198)
    _row(v, -346, 691, 2, 13, 202)
    _row(v, 80, 803, 1, 9, 188)
    _row(v, 1195, 705, 2, 12, 184)
    _row(v, 1905, 747, 2, 23, 222)
    _row(v, -1130, 1210, 4, 15, 212)
    _row(v, -227, 1402, 6, 28, 230)
    _row(v, 1192, 1374, 5, 10, 219)
    _festive_lane(v)

func _row(v, x: int, y: int, count: int, first: int, pitch: int, vertical := false):
    for i in count:
        var index := first + i
        var offset := Vector2(i * pitch, 9 * sin(index * 2.4))
        var point := Vector2(x, y) + (Vector2(offset.y, offset.x) if vertical else offset)
        var model := shops.shop(index)
        var width := pitch - 22
        var depth := 140 + index % 4 * 6
        var scale_y := 0.82 + 0.24 * (0.5 + sin(index * 4.21) * 0.5)
        if y > 500:
            scale_y *= 0.71
        model.scale = Vector3(width / 200.0, scale_y, depth / 150.0)
        if vertical:
            model.rotation.y = -PI/2
        var size := Vector2(depth, width) if vertical else Vector2(width, depth)
        var height := model.get_aabb().size.y * scale_y
        var tricks = v.mischief.SHOPS
        v.place(model, point, size, height * 100, tricks[index % tricks.size()])
        plots.append(Rect2(point - size/2, size))
        model.name = "Shop%d" % plots.size()

func _festive_lane(v):
    var game = v.game
    var lights := ["#ffc23e", "#ff4865", "#4ff0cd"]
    for x in [340, 620]:
        var a: Vector3 = game.world_pos(Vector2(x - 48, 280)) + Vector3.UP * 1.7
        for j in 8:
            var b: Vector3 = game.world_pos(Vector2(x - 48 + (j + 1)*12, 280))
            b.y = 1.7 - 0.24 * sin((j+1) * PI/8)
            var wire = game.box(v, (a+b)/2, Vector3(a.distance_to(b),0.022,0.022), "#503443")
            wire.rotation.z = atan2(b.y-a.y,b.x-a.x)
            game.ball(v, b - Vector3.UP*0.064, 0.048, lights[j%3], Vector3(1,1.3,1))
            a = b
    for x in game.HOUSE_X:
        var porch := OmniLight3D.new()
        porch.position = game.world_pos(Vector2(x, 319)) + Vector3.UP * 0.77
        porch.light_color = Color("#ffae48")
        porch.light_energy = 0.52
        porch.omni_range = 1.48
        v.add_child(porch)
