extends Control
# Skee-ball scoreboard: name and score, then nine balls or the clock, then the best so far.
const Pop = preload("res://pop.gd")

var sk
var who := ""
var total := ""             # these five are filled in by the bowling score code and not used here
var boxes: Array = []
var totals: Array = []
var now := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if sk == null:
		return
	var r := Rect2(3, 5, 176, 112)
	Pop.box(self, r, 26, Pop.PINK, Color.WHITE, 6, 0, 13)
	var fs := 27
	while fs > 13 and Pop.width(who, fs) > 150.0:
		fs -= 1
	Pop.text(self, who, r.position + Vector2(88, 38), fs, Color.WHITE, 0.26)
	Pop.text(self, str(sk.score), r.position + Vector2(88, 98), 62 if sk.score < 1000 else 52, Pop.YELLOW, 0.2)
	var mid := Rect2(191, 5, 950, 112)
	if sk.timed:
		Pop.box(self, mid, 22, Color("fff6d6"), Color("6d2bd9"), 5, 0, 11)
		var f: float = clampf(sk.left / sk.SECS, 0.0, 1.0)
		var bar := Rect2(mid.position + Vector2(180, 38), Vector2(mid.size.x - 210, 38))
		Pop.box(self, bar, 19, Color("d9cfb4"), Pop.INK, 4, 0)
		if f > 0.02:
			var hot: bool = sk.left <= 10.0
			var fill := StyleBoxFlat.new()
			fill.bg_color = Pop.AMBER if hot else Color("2fb86a")
			fill.set_corner_radius_all(14)
			draw_style_box(fill, Rect2(bar.position + Vector2(5, 5), Vector2(maxf((bar.size.x - 10) * f, 28.0), bar.size.y - 10)))
		Pop.text(self, str(ceili(sk.left)), mid.position + Vector2(94, 84), 76, Pop.PINK if sk.left <= 10.0 else Color("4b1a9e"))
		Pop.text(self, "%d BALLS" % sk.results.size() if sk.results.size() != 1 else "1 BALL", mid.position + Vector2(mid.size.x * 0.5 + 75, 100), 21, Color("4b1a9e"))
	else:
		var w := mid.size.x / 9.0
		for i in 9:
			var b := Rect2(mid.position.x + i * w, 5, w - 8, 112)
			var last := i == 8
			var on: bool = i == sk.results.size() and not sk.over
			Pop.box(self, b, 20, Color("ffe08a") if last else (Color("fff6d6") if on else Color.WHITE), Pop.AMBER if on or last else Color("6d2bd9"), 5, 0, 11)
			Pop.text(self, "x2" if last else str(i + 1), Vector2(b.get_center().x, 35), 23, Pop.PINK if last else Color("6d2bd9"))
			if i < sk.results.size():
				var n: int = sk.results[i]
				Pop.text(self, str(n) if n > 0 else "-", Vector2(b.get_center().x, 92), 46 if n < 100 else 40, Pop.PINK if n >= 50 else Color("4b1a9e"))
			elif on:
				draw_circle(Vector2(b.get_center().x, 76), 19, Pop.INK, true, -1.0, true)
				draw_circle(Vector2(b.get_center().x, 76), 15, Pop.AMBER if last else Color.WHITE, true, -1.0, true)
	var e := Rect2(1153, 5, 188, 112)
	Pop.box(self, e, 26, Pop.PURPLE, Color.WHITE, 6, 0, 13)
	Pop.text(self, "NEW BEST" if sk.new_best else "BEST", e.position + Vector2(94, 38), 25, Color.WHITE, 0.26)
	Pop.text(self, str(sk.best[sk.key()]), e.position + Vector2(94, 98), 56, Pop.YELLOW, 0.2)
	if sk.note != "":
		Pop.text(self, sk.note, Vector2(672, 178), 42, Pop.YELLOW, 0.26)
