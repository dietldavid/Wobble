extends SceneTree
## Schreibt die Schrift des Spiels als TrueType-Dateien nach fonts/. Quelle: scripts/ui/schrift.gd.
## Aufruf: bash tools/werk.sh skript tools/schrift_backen.gd, danach werk.sh import

const EM := 2048
const SIZE := 1230.0 ## Höhe eines Großbuchstabens von Mittellinie zu Mittellinie


func _init() -> void:
	bake("zuckerguss", 0.088, "Zuckerguss")
	bake("zuckerguss_dick", 0.122, "Zuckerguss Dick")
	quit()


func bake(file: String, thick: float, title: String) -> void:
	var chars: Array = Schrift.STRICHE.keys()
	chars.sort_custom(func(a: String, b: String) -> bool: return a.unicode_at(0) < b.unicode_at(0))
	var glyphs: Array[PackedByteArray] = [_glyph([]), PackedByteArray()] # fehlend, Leerzeichen
	var advance := PackedInt32Array([int(0.6 * SIZE), int(Schrift.SPACE * SIZE)])
	var bearing := PackedInt32Array([0, 0])
	var index := {" ": 1, char(0xA0): 1}
	var most := Vector2i.ZERO
	for c: String in chars:
		var shapes: Array[PackedVector2Array] = []
		var room := Schrift.room(c)
		for line: PackedVector2Array in Schrift.strokes(c):
			for poly: PackedVector2Array in _outline(line, thick):
				var moved := PackedVector2Array()
				for q in poly:
					moved.append(Vector2(q.x + room.x + thick, q.y + thick) * SIZE)
				shapes.append(moved)
		index[c] = glyphs.size()
		var points := 0
		var left := 1e9
		for s in shapes:
			points += s.size()
			for q in s:
				left = minf(left, q.x)
		most = Vector2i(maxi(most.x, points), maxi(most.y, shapes.size()))
		glyphs.append(_glyph(shapes))
		advance.append(roundi((room.y + 2.0 * thick) * SIZE))
		bearing.append(roundi(left))
	var bytes := _font(glyphs, advance, bearing, index, most, title, thick)
	var out := FileAccess.open("res://fonts/%s.ttf" % file, FileAccess.WRITE)
	out.store_buffer(bytes)
	out.close()
	print("%s: %d Zeichen, %d KB, höchstens %d Punkte" % [file, chars.size(), int(bytes.size() / 1024.0), most.x])


## Umriss eines Strichs; Punkte werden Kreise. Außen im Uhrzeigersinn, Löcher andersherum.
func _outline(line: PackedVector2Array, thick: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if line.size() == 2 and line[0].distance_to(line[1]) < 0.001:
		var dot := PackedVector2Array()
		for k in 36:
			var w := -TAU * k / 36.0
			dot.append(line[0] + Vector2(cos(w), sin(w)) * thick * 1.12)
		return [dot]
	var big := PackedVector2Array()
	for q in line:
		big.append(q * 1000.0)
	var ring := line[0].distance_to(line[line.size() - 1]) < 0.004
	var found: Array[PackedVector2Array] = []
	if ring:
		big.remove_at(big.size() - 1)
		found = Geometry2D.offset_polyline(big, thick * 1000.0, Geometry2D.JOIN_ROUND, Geometry2D.END_JOINED)
	else:
		found = Geometry2D.offset_polyline(big, thick * 1000.0, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
	var largest := 0
	for i in found.size():
		if absf(_area(found[i])) > absf(_area(found[largest])):
			largest = i
	var flip := _area(found[largest]) > 0.0
	for poly in found:
		if flip:
			poly.reverse()
		var small := PackedVector2Array()
		for q in poly:
			small.append(q / 1000.0)
		out.append(small)
	return out


func _area(poly: PackedVector2Array) -> float:
	var sum := 0.0
	for i in poly.size():
		sum += poly[i].cross(poly[(i + 1) % poly.size()])
	return sum * 0.5


func _buffer() -> StreamPeerBuffer:
	var b := StreamPeerBuffer.new()
	b.big_endian = true
	return b


func _glyph(shapes: Array) -> PackedByteArray:
	if shapes.is_empty():
		return PackedByteArray()
	var low := Vector2i(99999, 99999)
	var high := -low
	var ends := PackedInt32Array()
	var all: Array[Vector2i] = []
	for s: PackedVector2Array in shapes:
		var last := Vector2i(-99999, 0)
		var first := all.size()
		for q in s:
			var at := Vector2i(roundi(q.x), roundi(q.y))
			if at == last:
				continue
			last = at
			all.append(at)
			low = Vector2i(mini(low.x, at.x), mini(low.y, at.y))
			high = Vector2i(maxi(high.x, at.x), maxi(high.y, at.y))
		if all.size() > first + 1 and all[first] == all[all.size() - 1]:
			all.pop_back()
		ends.append(all.size() - 1)
	var b := _buffer()
	b.put_16(shapes.size())
	for v: int in [low.x, low.y, high.x, high.y]:
		b.put_16(v)
	for e in ends:
		b.put_u16(e)
	b.put_u16(0)
	for i in all.size():
		b.put_u8(0x41 if i == 0 else 0x01) # Punkt auf der Linie; 0x40: Teile überlappen sich
	var was := 0
	for q in all:
		b.put_16(q.x - was)
		was = q.x
	was = 0
	for q in all:
		b.put_16(q.y - was)
		was = q.y
	while b.data_array.size() % 4:
		b.put_u8(0)
	return b.data_array


func _font(glyphs: Array[PackedByteArray], advance: PackedInt32Array, bearing: PackedInt32Array, index: Dictionary, most: Vector2i, title: String, thick: float) -> PackedByteArray:
	var up := int(1.62 * SIZE)
	var down := int(0.4 * SIZE)
	var widest := 0
	for w in advance:
		widest = maxi(widest, w)
	var glyf := _buffer()
	var loca := _buffer()
	for g in glyphs:
		loca.put_u32(glyf.data_array.size())
		if g.size():
			glyf.put_data(g)
	loca.put_u32(glyf.data_array.size())
	var head := _buffer()
	head.put_u32(0x00010000)
	head.put_u32(0x00010000)
	head.put_u32(0)
	head.put_u32(0x5F0F3CF5)
	head.put_u16(0x0003)
	head.put_u16(EM)
	head.put_64(3850000000)
	head.put_64(3850000000)
	for v: int in [-300, -down, widest + 300, up]:
		head.put_16(v)
	head.put_u16(1)
	head.put_u16(8)
	head.put_16(2)
	head.put_16(1)
	head.put_16(0)
	var hhea := _buffer()
	hhea.put_u32(0x00010000)
	hhea.put_16(up)
	hhea.put_16(-down)
	hhea.put_16(0)
	hhea.put_u16(widest)
	for v: int in [-300, -300, widest, 1, 0, 0, 0, 0, 0, 0, 0]:
		hhea.put_16(v)
	hhea.put_u16(glyphs.size())
	var maxp := _buffer()
	maxp.put_u32(0x00010000)
	for v: int in [glyphs.size(), most.x, most.y, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0]:
		maxp.put_u16(v)
	var hmtx := _buffer()
	for i in glyphs.size():
		hmtx.put_u16(advance[i])
		hmtx.put_16(bearing[i])
	var tall := int((1.0 + 2.0 * thick) * SIZE)
	var os2 := _buffer()
	os2.put_u16(4)
	os2.put_16(int(widest * 0.5))
	for v: int in [800, 5, 0]:
		os2.put_u16(v)
	for v: int in [1300, 1200, 0, 280, 1300, 1200, 0, 960, 100, 500, 0]:
		os2.put_16(v)
	for i in 10: # Panose
		os2.put_u8(0)
	for v: int in [0x3, 0, 0, 0]:
		os2.put_u32(v)
	os2.put_data("WOBL".to_ascii_buffer())
	os2.put_u16(0x0020)
	os2.put_u16(0x20)
	os2.put_u16(0xFFFF)
	os2.put_16(up)
	os2.put_16(-down)
	os2.put_16(0)
	os2.put_u16(up)
	os2.put_u16(down)
	os2.put_u32(1)
	os2.put_u32(0)
	os2.put_16(int(tall * 0.72))
	os2.put_16(tall)
	os2.put_u16(0)
	os2.put_u16(32)
	os2.put_u16(2)
	# cmap, Format 4: zusammenhängende Bereiche von Zeichen
	var codes: Array[int] = []
	for c: String in index:
		codes.append(c.unicode_at(0))
	codes.sort()
	var parts: Array = []
	for code in codes:
		if parts.size() and parts[-1][1] == code - 1 and index[char(code)] == index[char(code - 1)] + 1:
			parts[-1][1] = code
		else:
			parts.append([code, code])
	parts.append([0xFFFF, 0xFFFF])
	var n := parts.size()
	var cmap := _buffer()
	for v: int in [0, 1, 3, 1]:
		cmap.put_u16(v)
	cmap.put_u32(12)
	var power := int(floor(log(n) / log(2.0) + 0.0001))
	for v: int in [4, 16 + n * 8, 0, n * 2, 2 * (1 << power), power, n * 2 - 2 * (1 << power)]:
		cmap.put_u16(v)
	for p: Array in parts:
		cmap.put_u16(p[1])
	cmap.put_u16(0)
	for p: Array in parts:
		cmap.put_u16(p[0])
	for p: Array in parts:
		cmap.put_u16((int(index[char(p[0])]) - int(p[0])) & 0xFFFF if p[0] != 0xFFFF else 1)
	for p: Array in parts:
		cmap.put_u16(0)
	var kern := _buffer()
	var pairs: Array = []
	for pair: String in Schrift.ENGER:
		pairs.append([index[pair[0]], index[pair[1]], roundi(Schrift.ENGER[pair] * SIZE)])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] * 65536 + a[1] < b[0] * 65536 + b[1])
	power = int(floor(log(pairs.size()) / log(2.0) + 0.0001))
	for v: int in [0, 1, 0, 14 + pairs.size() * 6, 0x0001, pairs.size(), 6 * (1 << power), power, pairs.size() * 6 - 6 * (1 << power)]:
		kern.put_u16(v)
	for p: Array in pairs:
		kern.put_u16(p[0])
		kern.put_u16(p[1])
		kern.put_16(p[2])
	var names := _buffer()
	var texts := [title, "Regular", title, title, "1.0", title.replace(" ", "")]
	names.put_u16(0)
	names.put_u16(texts.size())
	names.put_u16(6 + texts.size() * 12)
	var words := PackedByteArray()
	for i in texts.size():
		var raw := (texts[i] as String).to_utf16_buffer()
		for k in range(0, raw.size(), 2):
			var x := raw[k]
			raw[k] = raw[k + 1]
			raw[k + 1] = x
		for v: int in [3, 1, 0x409, i + 1, raw.size(), words.size()]:
			names.put_u16(v)
		words.append_array(raw)
	names.put_data(words)
	var post := _buffer()
	post.put_u32(0x00030000)
	post.put_u32(0)
	post.put_16(-150)
	post.put_16(100)
	for i in 5:
		post.put_u32(0)
	var tables := {"OS/2": os2, "cmap": cmap, "glyf": glyf, "head": head, "hhea": hhea, "hmtx": hmtx, "kern": kern, "loca": loca, "maxp": maxp, "name": names, "post": post}
	var out := _buffer()
	out.put_u32(0x00010000)
	power = int(floor(log(tables.size()) / log(2.0) + 0.0001))
	for v: int in [tables.size(), 16 * (1 << power), power, tables.size() * 16 - 16 * (1 << power)]:
		out.put_u16(v)
	var at := 12 + tables.size() * 16
	var body := PackedByteArray()
	var head_at := 0
	for tag: String in tables:
		var data: PackedByteArray = tables[tag].data_array
		var real := data.size()
		while data.size() % 4:
			data.append(0)
		if tag == "head":
			head_at = at + body.size()
		out.put_data(tag.to_ascii_buffer())
		out.put_u32(_sum(data))
		out.put_u32(at + body.size())
		out.put_u32(real)
		body.append_array(data)
	out.put_data(body)
	var file := out.data_array
	var check := (0xB1B0AFBA - _sum(file)) & 0xFFFFFFFF
	for i in 4:
		file[head_at + 8 + i] = (check >> (24 - 8 * i)) & 0xFF
	return file


func _sum(data: PackedByteArray) -> int:
	var sum := 0
	for i in range(0, data.size() - 3, 4):
		sum = (sum + (data[i] << 24 | data[i + 1] << 16 | data[i + 2] << 8 | data[i + 3])) & 0xFFFFFFFF
	return sum
