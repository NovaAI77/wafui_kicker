extends Control
# The scoreboard: her name and score, then ten frames.
const Pop = preload("res://pop.gd")
const W := 1344.0

var who := ""
var total := "0"
var boxes: Array = []       # per frame: what is in each little box
var totals: Array = []
var now := 0                # frame being played, -1 when the game is over


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(W, 150)
	size = Vector2(W, 150)


func _draw() -> void:
	var r := Rect2(3, 5, 176, 112)
	Pop.box(self, r, 26, Pop.PINK, Color.WHITE, 6, 0, 13)
	var gl := StyleBoxFlat.new()
	gl.bg_color = Color(1, 1, 1, 0.2)
	gl.corner_radius_top_left = 19
	gl.corner_radius_top_right = 19
	draw_style_box(gl, Rect2(r.position + Vector2(7, 7), Vector2(r.size.x - 14, 37)))
	var fs := 27
	while fs > 13 and Pop.width(who, fs) > 150.0:
		fs -= 1
	Pop.text(self, who, r.position + Vector2(88, 38), fs, Color.WHITE, 0.26)
	Pop.text(self, total, r.position + Vector2(88, 98), 62, Pop.YELLOW, 0.2)
	var x := 191.0
	for i in 10:
		var w := 104.0 if i < 9 else 148.0
		var on := i == now
		var main: Color = Pop.AMBER if on else Pop.PURPLE
		Pop.box(self, Rect2(x, 5, w, 112), 20, Color("fff6d6") if on else Color.WHITE, Pop.AMBER if on else Color("6d2bd9"), 5, 0, 11)
		var tab := StyleBoxFlat.new()
		tab.bg_color = main
		tab.corner_radius_top_left = 15
		tab.corner_radius_top_right = 15
		draw_style_box(tab, Rect2(x + 4, 9, w - 8, 32))
		Pop.text(self, str(i + 1), Vector2(x + w * 0.5, 33), 23, Color.WHITE)
		var n := 2 if i < 9 else 3
		for q in n:
			var v: String = boxes[i][q] if i < boxes.size() and q < boxes[i].size() else ""
			var b := Rect2(x + w * 0.5 - n * 21.0 + q * 42.0 + 2, 47, 38, 29)
			var c := Color("efe6ff") if not on or v == "" else Color("ffe08a")
			var ink := Color("4b1a9e")
			if v == "X":
				c = Pop.PINK
				ink = Color.WHITE
			elif v == "/":
				c = Pop.SKY
				ink = Color.WHITE
			var sb := StyleBoxFlat.new()
			sb.bg_color = c
			sb.set_corner_radius_all(9)
			draw_style_box(sb, b)
			if v != "":
				Pop.text(self, v, b.position + Vector2(19, 23), 25, ink)
		if i < totals.size():
			Pop.text(self, str(totals[i]), Vector2(x + w * 0.5, 108), 31, Pop.PINK)
		x += w + 8.0
