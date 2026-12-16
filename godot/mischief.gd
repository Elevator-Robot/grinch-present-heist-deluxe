extends Node3D
## Repeatable street pranks. E still handles doors and the getaway.
const SHOPS = ["cocoa", "potions", "cookies", "hat", "candles", "books", "toys", "mail"]
const STALLS = ["sweets", "cookies", "toys"]
# Action label, debris and punchline. All use the same hearing rules as a toppled lamp.
const TRICKS = {
    "door": ["RING AND RUN", "snow", "Special delivery! Nobody's here."],
    "sleigh": ["JINGLE SLEIGH", "sweets", "Stealth mode. Very jingly."],
    "mill": ["CRANK THE MILL", "snow", "Blizzard setting!"],
    "pine": ["SHAKE DOWN SNOW", "snow", "Instant blizzard!"],
    "holly": ["FLATTEN HOLLY", "berries", "Berry jam!"],
    "cocoa": ["POP MARSHMALLOWS", "snow", "Extra marshmallows. Everywhere."],
    "potions": ["SHAKE POTIONS", "berries", "Definitely not a love potion."],
    "hat": ["TIP THE HAT", "snow", "Hats off to me!"],
    "candles": ["RATTLE CANDLES", "snow", "Make a wish!"],
    "books": ["SHAKE OUT PAGES", "mail", "Spoiler! The thief gets away."],
    "mail": ["SCATTER MAIL", "mail", "Return to sender!"],
    "sweets": ["SPILL PEPPERMINTS", "sweets", "Mint condition. Mostly."],
    "cookies": ["RAID COOKIE TIN", "cookies", "Five-second rule!"],
    "toys": ["DUMP TOY BOX", "toys", "Some assembly required."]
}
const DURATION = 1.6

class Target:
    var node: Node3D
    var base: Rect2
    var kind: String
    var pose: Transform3D
    var time := 0.0

    func edge(p: Vector2) -> Vector2:
        return p.clamp(base.position, base.end)

var targets: Array[Target] = []
var moving: Array[Target] = []
var flattened: Array[Target] = []
var scatter := preload("res://scatter.gd").new()

func _ready():
    add_child(scatter)

func register(node: Node3D, base: Rect2, kind: String):
    var target := Target.new()
    target.node = node
    target.base = base
    target.pose = node.transform
    target.kind = kind
    targets.append(target)

func nearest(p: Vector2) -> Target:
    var best: Target
    var distance := 62.0 * 62.0
    for item in targets:
        var d := item.edge(p).distance_squared_to(p)
        if d < distance and item.time == 0 and not item in flattened:
            distance = d
            best = item
    return best

func hint(p: Vector2) -> String:
    var item := nearest(p)
    return "F  " + TRICKS[item.kind][0] if item else ""

func trigger(g) -> bool:
    var item := nearest(g.player)
    if not item:
        return false
    var hit := item.edge(g.player)
    var outward := hit.direction_to(g.player)
    var at: Vector3 = g.world_pos(hit) + Vector3.UP * (0.32 if item.kind == "holly" else 0.83)
    var trick: Array = TRICKS[item.kind]
    item.time = DURATION
    moving.append(item)
    if item.kind == "holly":
        flattened.append(item)
        g.village.solids.erase(item.base.grow(10))
    if item.kind in ["door", "sleigh"]:
        g.village.chime(1.5 if item.kind == "door" else 1.9)
    scatter.burst(at, trick[1], outward)
    g.hero3d.prank()
    g.say(trick[2])
    g.mischief_noise(hit)
    return true

func tick(delta: float, village):
    scatter.tick(delta)
    for i in range(moving.size() - 1, -1, -1):
        var item := moving[i]
        item.time = maxf(0, item.time - delta)
        var t := 1.0 - item.time / DURATION
        var wobble := sin(6 * PI * t) * (1.0 - t)
        item.node.transform = item.pose
        match item.kind:
            "holly":
                item.node.scale.y = 1.0 - 0.84 * smoothstep(0.0, 0.18, t)
            "mill":
                # The village sets the idle rotation before this extra spin.
                village.landmarks.sails.rotation.z -= 3 * TAU * (1.0 - pow(1.0 - t, 3))
            "sleigh":
                item.node.position.y += absf(wobble) * 0.19
                item.node.rotation.z += wobble * 0.14
            "pine", "hat":
                item.node.rotation.z += wobble * (0.26 if item.kind == "pine" else 0.085)
            _:
                item.node.scale.y *= 1.0 + 0.075 * wobble
        if item.time == 0:
            moving.remove_at(i)

func reset(village):
    scatter.reset()
    for item in moving:
        item.time = 0.0
        item.node.transform = item.pose
    for item in flattened:
        item.node.transform = item.pose
        village.solids.append(item.base.grow(10))
    moving.clear()
    flattened.clear()
