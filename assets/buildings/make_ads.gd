extends SceneTree
## Draws the pictures on the big LED screens (ads/*.png) and their materials.
## The brands are made up, and the text is in the project's own fonts. Needs a
## window, so no --headless:
##   godot --path . -s assets/buildings/make_ads.gd

const OUT := "res://assets/buildings/ads/"
const AMBER := Color8(255, 140, 38)
const GREEN := Color8(120, 255, 40)
const RED := Color8(255, 42, 18)
const BONE := Color8(255, 226, 190)
const SHAPES := {"": [Vector2(704, 512), Vector2i(150, 109)], "_tall": [Vector2(384, 512), Vector2i(100, 133)]}

const MATERIAL := """[gd_resource type="ShaderMaterial" format=3]

[ext_resource type="Shader" path="res://art/shaders/ad.gdshader" id="0"]
[ext_resource type="Texture2D" path="res://assets/buildings/ads/%s.png" id="1"]

[resource]
shader = ExtResource("0")
shader_parameter/motif = 4
shader_parameter/picture = ExtResource("1")
shader_parameter/color = Color(0.9, 0.5, 0.2, 1)
shader_parameter/dots = Vector2(%d, %d)
shader_parameter/power = 2.2
"""

var pen: Node2D
var w: float
var h: float


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await process_frame
	for ad: Callable in [halcyon, meridian, corazon, koro, argent, lnb]:
		for shape: String in SHAPES:
			var size: Vector2 = SHAPES[shape][0]
			var dots: Vector2i = SHAPES[shape][1]
			var view := SubViewport.new()
			view.size = size * 2.0
			view.msaa_2d = Viewport.MSAA_8X
			view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			pen = Node2D.new()
			pen.scale = Vector2(2, 2)
			w = size.x
			h = size.y
			pen.draw.connect(ad)
			view.add_child(pen)
			root.add_child(view)
			for i in 3:
				await process_frame
			var image := view.get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			image.resize(int(w), int(h), Image.INTERPOLATE_LANCZOS)
			var id := String(ad.get_method()) + shape
			image.save_png(OUT + id + ".png")
			var file := FileAccess.open("res://assets/buildings/ad_%s.tres" % id, FileAccess.WRITE)
			file.store_string(MATERIAL % [id, dots.x, dots.y])
			view.queue_free()
	quit()


# --- Pens ---

func back(color := Color8(6, 6, 5)) -> void:
	pen.draw_rect(Rect2(0, 0, w, h), color)


## Centered text, smaller if it would not fit.
func words(text: String, x: float, y: float, size: float, color := BONE, font := "menu_bold") -> void:
	var face: Font = load("res://assets/fonts/%s.ttf" % font)
	var wide := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * size / 64.0
	size *= minf(1.0, w * 0.9 / wide)
	wide = minf(wide, w * 0.9)
	pen.draw_set_transform(Vector2(x - wide / 2.0, y + size * 0.35), 0.0, Vector2.ONE * size / 64.0)
	pen.draw_string(face, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, color)
	pen.draw_set_transform(Vector2.ZERO)


func line(points: PackedVector2Array, color: Color, width := 6.0) -> void:
	pen.draw_polyline(points, color, width)


func box(x0: float, y0: float, x1: float, y1: float, color: Color, corner := 0.0, edge := Color.TRANSPARENT, width := 0.0) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = edge
	style.set_border_width_all(int(width))
	style.set_corner_radius_all(int(corner))
	style.corner_detail = 12
	pen.draw_style_box(style, Rect2(x0, y0, x1 - x0, y1 - y0))


# --- Adverts ---

## Sleep implants.
func halcyon() -> void:
	back()
	for i in 9:
		var wave := PackedVector2Array()
		for x in range(0, int(w) + 9, 8):
			wave.append(Vector2(x, h * (0.30 + i * 0.045) + sin(x / w * 9.0 + i * 0.5) * (16.0 - i * 1.6)))
		line(wave, Color(GREEN * (0.18 + i * 0.05), 1.0), 3.0)
	var r := h * 0.085
	box(w / 2 - r * 2.6, h * 0.30 - r, w / 2 + r * 2.6, h * 0.30 + r, GREEN, r)
	box(w / 2 - r * 2.6, h * 0.30 - r, w / 2, h * 0.30 + r, BONE, r)
	pen.draw_rect(Rect2(w / 2 - r, h * 0.30 - r, r, r * 2), BONE)
	words("HALCYON", w / 2, h * 0.74, h * 0.17)
	words("Sleep in ninety minutes.", w / 2, h * 0.88, h * 0.062, GREEN, "menu")


## Flights off the planet.
func meridian() -> void:
	back()
	var middle := Vector2(w / 2, h * 1.12)
	pen.draw_circle(middle, h * 0.62, Color8(52, 18, 6), true, -1, true)
	pen.draw_arc(middle, h * 0.62, PI, TAU, 90, AMBER, 5)
	for k: float in [0.52, 0.42, 0.3]:
		pen.draw_arc(middle, h * k, PI * 1.1, PI * 1.85, 60, Color8(120, 50, 14), 3)
	var climb := PackedVector2Array()
	for t in range(0, 101, 2):
		climb.append(Vector2(w * (0.14 + t * 0.0068), h * (0.62 - 0.5 * pow(t / 100.0, 2.2))))
	line(climb, RED, 5)
	pen.draw_circle(climb[-1], 9, BONE)
	words("MERIDIAN ORBITAL", w / 2, h * 0.69, h * 0.12)
	words("One way from 11,900", w / 2, h * 0.80, h * 0.066, AMBER, "menu")
	words("Terminal 6   Nightly", w / 2, h * 0.90, h * 0.055, BONE, "menu")


## Artificial hearts, on credit.
func corazon() -> void:
	back()
	var at := Vector2(w / 2, h * 0.33)
	var s := h * 0.0145
	var heart := PackedVector2Array()
	for i in 90:
		var t := i * TAU / 90.0
		heart.append(at + s * Vector2(16 * pow(sin(t), 3), -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))))
	pen.draw_colored_polygon(heart, Color8(90, 10, 4))
	heart.append(heart[0])
	line(heart, RED, 6)
	line([Vector2(w * 0.06, at.y), at + Vector2(-9, 0) * s, at + Vector2(-5, -8) * s, at + Vector2(0, 9) * s, at + Vector2(4, -4) * s, at + Vector2(7, 0) * s, Vector2(w * 0.94, at.y)], BONE, 5)
	words("CORAZON", w / 2, h * 0.74, h * 0.16)
	words("A new heart by Friday. Pay monthly.", w / 2, h * 0.88, h * 0.058, RED, "menu")


## Instant noodles.
func koro() -> void:
	back(Color8(38, 6, 2))
	var x := w / 2
	pen.draw_colored_polygon([Vector2(x - h * 0.17, h * 0.24), Vector2(x + h * 0.17, h * 0.24), Vector2(x + h * 0.125, h * 0.62), Vector2(x - h * 0.125, h * 0.62)], BONE)
	pen.draw_colored_polygon([Vector2(x - h * 0.1595, h * 0.33), Vector2(x + h * 0.1595, h * 0.33), Vector2(x + h * 0.138, h * 0.51), Vector2(x - h * 0.138, h * 0.51)], RED)
	box(x - h * 0.19, h * 0.215, x + h * 0.19, h * 0.25, AMBER, 6)
	words("KORO", x, h * 0.42, h * 0.085)
	for i in 3:
		var steam := PackedVector2Array()
		for t in range(0, 46, 2):
			steam.append(Vector2(x + (i - 1) * h * 0.08 + sin(t / 6.0) * 7.0, h * (0.185 - t * 0.0028)))
		line(steam, AMBER, 5)
	words("HOT IN 60 SECONDS", x, h * 0.76, h * 0.10)
	words("Machine on every corner. 3.50", x, h * 0.88, h * 0.056, AMBER, "menu")


## Hands made of steel.
func argent() -> void:
	back()
	var x := w / 2
	var y := h * 0.58
	var k := h / 512.0
	var steel := Color8(92, 84, 74)
	line([Vector2(x + 44 * k, y - 26 * k), Vector2(x + 84 * k, y - 66 * k), Vector2(x + 96 * k, y - 112 * k)], BONE, 24 * k)
	line([Vector2(x + 44 * k, y - 26 * k), Vector2(x + 84 * k, y - 66 * k), Vector2(x + 95 * k, y - 108 * k)], steel, 17 * k)
	box(x - 52 * k, y - 104 * k, x + 52 * k, y, steel, 16 * k, BONE, 4)
	box(x - 34 * k, y + 6 * k, x + 34 * k, y + 44 * k, steel, 6 * k, BONE, 4)
	var lengths := [118, 142, 134, 104]
	for i in 4:
		var left := x + (-40 + i * 27) * k
		var top := y - 110 * k
		for part: float in [0.42, 0.32, 0.24]:
			var long: float = lengths[i] * part * k
			box(left - 11 * k, top - long, left + 11 * k, top - 3 * k, steel, 7 * k, BONE, 3)
			top -= long
	pen.draw_arc(Vector2(x, y - 52 * k), 15 * k, 0, TAU, 40, GREEN, 5)
	words("ARGENT", x, h * 0.78, h * 0.14)
	words("Better than the one you had.", x, h * 0.90, h * 0.055, GREEN, "menu")


## The bank from the second job.
func lnb() -> void:
	back()
	var x := w / 2
	pen.draw_colored_polygon([Vector2(x, h * 0.10), Vector2(x + h * 0.27, h * 0.24), Vector2(x - h * 0.27, h * 0.24)], AMBER)
	for i in 5:
		var column := x + (i - 2) * h * 0.108
		box(column - h * 0.022, h * 0.26, column + h * 0.022, h * 0.46, AMBER)
	box(x - h * 0.27, h * 0.475, x + h * 0.27, h * 0.505, AMBER)
	words("LAST NATIONAL", x, h * 0.64, h * 0.115, BONE, "menu_bold")
	words("A loan in forty seconds.", x, h * 0.77, h * 0.066, AMBER, "menu")
	words("Security required. Rates from 19.9%", x, h * 0.89, h * 0.046, Color8(170, 130, 90), "menu")
