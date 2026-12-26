extends Node
## Backt die Texturen der Wasser- und Himmelswelt auf der Grafikkarte und legt sie unter
## models/becken/welt_*.res ab. Läuft nur beim Entwickeln: werk.sh bild b90-backen-<nummer>.

const OUT := "res://models/becken/welt_%s.res"


func bake(which: int) -> void:
	match which:
		_: push_warning("Unbekannte Backnummer %d" % which)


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
	img.generate_mipmaps()
	if squeeze:
		img.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
	var tex := ImageTexture.create_from_image(img)
	ResourceSaver.save(tex, OUT % file, ResourceSaver.FLAG_COMPRESS)
	print("gebacken: ", OUT % file, " ", img.get_size(), " %.1f MB" % (img.get_data().size() / 1048576.0))
