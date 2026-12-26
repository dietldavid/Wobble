extends Node
## Backt die Texturen der Wasser- und Himmelswelt auf der Grafikkarte und legt sie unter
## models/becken/welt_*.res ab. Läuft nur beim Entwickeln: werk.sh bild b90-backen-<nummer>.

const OUT := "res://models/becken/welt_%s.res"


func bake(which: int) -> void:
	var shader := load("res://shaders/becken/backen.gdshader") as Shader
	match which:
		1: store(await paint(shader, Vector2i(2048, 2048), 256, {"kind": 0}), "sahne", Image.FORMAT_RGBA8, true)
		2: store(await paint(shader, Vector2i(1024, 1024), 128, {"kind": 1}), "haut", Image.FORMAT_RGBA8, true)
		3:
			store(await paint(shader, Vector2i(512, 512), 256, {"kind": 2}), "wellen")
			store(await paint(shader, Vector2i(1024, 1024), 256, {"kind": 3}), "watte", Image.FORMAT_RG8)
			store(await paint(shader, Vector2i(2048, 1024), 256, {"kind": 4}), "zwiebel", Image.FORMAT_RG8)
		4: store(await paint(load("res://shaders/becken/backen_wolken.gdshader") as Shader, Vector2i(4096, 1024), 128), "wolken", Image.FORMAT_RGBA8, true)

## Zeichnet einen Canvas-Shader in Kacheln (damit die Grafikkarte nie lange am Stück rechnet) und
## liefert das Ergebnis als Bild mit halben Fließkommazahlen. Der Shader bekommt tile = (x, y, b, h) in 0..1.
func paint(shader: Shader, size: Vector2i, tile := 512, values := {}) -> Image:
	var out := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBAH)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key: String in values:
		mat.set_shader_parameter(key, values[key])
	var piece := Vector2i(mini(tile, size.x), mini(tile, size.y))
	var rect := ColorRect.new()
	rect.size = piece
	rect.material = mat
	var view := SubViewport.new()
	view.size = piece
	view.use_hdr_2d = true
	view.transparent_bg = true
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(rect)
	add_child(view)
	for y in range(0, size.y, piece.y):
		for x in range(0, size.x, piece.x):
			mat.set_shader_parameter("tile", Vector4(float(x) / size.x, float(y) / size.y, float(piece.x) / size.x, float(piece.y) / size.y))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := view.get_texture().get_image()
			if img.get_format() != Image.FORMAT_RGBAH:
				img.convert(Image.FORMAT_RGBAH)
			out.blit_rect(img, Rect2i(Vector2i.ZERO, piece), Vector2i(x, y))
	view.queue_free()
	return out


## Speichert ein Bild als Textur mit Verkleinerungsstufen.
func store(img: Image, file: String, format := Image.FORMAT_RGBA8, squeeze := false) -> void:
	img.convert(format)
	if not DirAccess.dir_exists_absolute("res://shots"):
		DirAccess.make_dir_absolute("res://shots")
	var look := img.duplicate() as Image # Vorschau ohne Alpha
	look.convert(Image.FORMAT_RGB8)
	look.save_png("res://shots/b90_t_%s.png" % file)
	img.generate_mipmaps()
	if squeeze:
		img.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
	var tex := ImageTexture.create_from_image(img)
	ResourceSaver.save(tex, OUT % file, ResourceSaver.FLAG_COMPRESS)
	print("gebacken: ", OUT % file, " ", img.get_size(), " %.1f MB" % (img.get_data().size() / 1048576.0))
