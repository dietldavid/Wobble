class_name Schrift
## Die Schrift des Spiels, selbst gezeichnet: runde Linien wie aus dem Spritzbeutel. Aus denselben
## Strichen entstehen die Schriftdateien in fonts/ (tools/schrift_backen.gd), die glänzenden
## Titel (Zuckertitel) und Buchstaben als Körper in der Welt (letter).

## Je Zeichen: Randform links und rechts (I gerade, O rund, V schräg), Breite, Striche.
## Höhe 0 = Grundlinie, 1 = Großbuchstabe. m = ansetzen, l = Linie, q = Bogen über einen Punkt,
## a = Ellipse (Mitte, Radien, von Grad, bis Grad).
const STRICHE := {
	"A": "VV .70 m 0 0 l .27 .88 q .35 1.1 .43 .88 l .7 0 m .12 .33 l .58 .33",
	"B": "IO .56 m 0 0 l 0 1 l .27 1 a .27 .755 .245 .245 90 -90 l 0 .51 m .27 .51 l .3 .51 a .3 .255 .26 .255 90 -90 l 0 0",
	"C": "OV .66 a .4 .5 .4 .5 48 312",
	"D": "IO .64 m 0 0 l 0 1 l .2 1 a .2 .5 .44 .5 90 -90 l 0 0",
	"E": "IV .5 m .5 1 l 0 1 l 0 0 l .5 0 m 0 .52 l .42 .52",
	"F": "IV .48 m .48 1 l 0 1 l 0 0 m 0 .5 l .4 .5",
	"G": "OI .8 a .41 .5 .41 .5 50 345 l .8 .46 l .48 .46",
	"H": "II .6 m 0 0 l 0 1 m .6 0 l .6 1 m 0 .5 l .6 .5",
	"I": "II 0 m 0 0 l 0 1",
	"J": "VI .42 m .42 1 l .42 .27 a .2 .27 .22 .27 0 -165",
	"K": "IV .56 m 0 0 l 0 1 m .54 1 l 0 .42 m .19 .62 l .57 0",
	"L": "IV .48 m 0 1 l 0 0 l .48 0",
	"M": "II .78 m 0 0 l .03 1 l .39 .32 l .75 1 l .78 0",
	"N": "II .62 m 0 0 l 0 1 l .62 0 l .62 1",
	"O": "OO .84 a .42 .5 .42 .5 0 360",
	"P": "IO .54 m 0 0 l 0 1 l .26 1 a .26 .71 .28 .29 90 -90 l 0 .42",
	"Q": "OO .84 a .42 .5 .42 .5 0 360 m .5 .24 l .82 -.07",
	"R": "IV .56 m 0 0 l 0 1 l .26 1 a .26 .71 .28 .29 90 -90 l 0 .42 m .28 .42 l .57 0",
	"S": "OO .56 a .285 .745 .265 .255 38 270 a .285 .245 .285 .245 90 -142",
	"T": "VV .66 m 0 1 l .66 1 m .33 1 l .33 0",
	"U": "II .6 m 0 1 l 0 .3 a .3 .3 .3 .3 180 360 l .6 1",
	"V": "VV .68 m 0 1 l .27 .12 q .34 -.1 .41 .12 l .68 1",
	"W": "VV 1.0 m 0 1 l .22 0 l .5 .74 l .78 0 l 1 1",
	"X": "VV .6 m 0 1 l .6 0 m .6 1 l 0 0",
	"Y": "VV .64 m 0 1 l .32 .46 l .64 1 m .32 .46 l .32 0",
	"Z": "VV .58 m .02 1 l .57 1 l 0 0 l .58 0",
	"Ä": "VV .70 m 0 0 l .27 .88 q .35 1.1 .43 .88 l .7 0 m .12 .33 l .58 .33 m .13 1.27 l .13 1.27 m .57 1.27 l .57 1.27",
	"Ö": "OO .84 a .42 .5 .42 .5 0 360 m .23 1.32 l .23 1.32 m .61 1.32 l .61 1.32",
	"Ü": "II .6 m 0 1 l 0 .3 a .3 .3 .3 .3 180 360 l .6 1 m .13 1.3 l .13 1.3 m .47 1.3 l .47 1.3",
	"a": "OI .56 a .28 .35 .28 .35 0 360 m .56 .7 l .56 0",
	"b": "IO .56 m 0 1.02 l 0 0 m .56 .35 a .28 .35 .28 .35 0 360",
	"c": "OV .48 a .3 .35 .3 .35 50 310",
	"d": "OI .56 a .28 .35 .28 .35 0 360 m .56 1.02 l .56 0",
	"e": "OV .58 m .02 .36 l .6 .36 a .3 .35 .3 .35 2 312",
	"f": "VV .36 m .39 1.01 q .13 1.06 .13 .78 l .13 0 m 0 .66 l .35 .66",
	"g": "OI .56 a .28 .35 .28 .35 0 360 m .56 .7 l .56 -.06 a .29 -.06 .27 .26 0 -148",
	"h": "II .52 m 0 1.02 l 0 0 m 0 .42 a .26 .42 .26 .28 180 0 l .52 0",
	"i": "II 0 m 0 .7 l 0 0 m 0 1.02 l 0 1.02",
	"j": "VI .16 m .16 .7 l .16 -.08 q .16 -.34 -.06 -.32 m .16 1.02 l .16 1.02",
	"k": "IV .46 m 0 1.02 l 0 0 m .44 .7 l 0 .28 m .16 .42 l .47 0",
	"l": "IV .12 m 0 1.02 l 0 .18 q 0 0 .14 0",
	"m": "II .88 m 0 .7 l 0 0 m 0 .44 a .22 .44 .22 .26 180 0 l .44 0 m .44 .44 a .66 .44 .22 .26 180 0 l .88 0",
	"n": "II .52 m 0 .7 l 0 0 m 0 .42 a .26 .42 .26 .28 180 0 l .52 0",
	"o": "OO .6 a .3 .35 .3 .35 0 360",
	"p": "IO .56 m 0 .7 l 0 -.32 m .56 .35 a .28 .35 .28 .35 0 360",
	"q": "OI .56 a .28 .35 .28 .35 0 360 m .56 .7 l .56 -.32",
	"r": "IV .34 m 0 .7 l 0 0 m 0 .38 a .28 .38 .28 .32 180 75",
	"s": "OO .45 a .225 .52 .205 .18 38 270 a .225 .17 .225 .17 90 -142",
	"t": "VV .35 m .13 .95 l .13 .2 q .13 -.02 .35 .02 m 0 .68 l .34 .68",
	"u": "II .52 m 0 .7 l 0 .28 a .26 .28 .26 .28 180 360 m .52 .7 l .52 0",
	"v": "VV .54 m 0 .7 l .21 .1 q .27 -.07 .33 .1 l .54 .7",
	"w": "VV .82 m 0 .7 l .19 0 l .41 .54 l .63 0 l .82 .7",
	"x": "VV .48 m 0 .7 l .48 0 m .48 .7 l 0 0",
	"y": "VV .54 m 0 .7 l .28 .04 m .54 .7 l .22 -.16 q .15 -.34 -.02 -.31",
	"z": "VV .48 m .02 .7 l .47 .7 l 0 0 l .48 0",
	"ä": "OI .56 a .28 .35 .28 .35 0 360 m .56 .7 l .56 0 m .12 1.02 l .12 1.02 m .46 1.02 l .46 1.02",
	"ö": "OO .6 a .3 .35 .3 .35 0 360 m .13 1.02 l .13 1.02 m .47 1.02 l .47 1.02",
	"ü": "II .52 m 0 .7 l 0 .28 a .26 .28 .26 .28 180 360 m .52 .7 l .52 0 m .09 1.02 l .09 1.02 m .43 1.02 l .43 1.02",
	"ß": "IO .54 m 0 0 l 0 .76 a .235 .77 .235 .25 180 -75 m .3 .53 a .27 .265 .28 .265 84 -110",
	"é": "OV .58 m .02 .36 l .6 .36 a .3 .35 .3 .35 2 312 m .24 .98 l .4 1.12",
	"0": "OO .6 a .3 .5 .3 .5 0 360",
	"1": "VI .28 m 0 .76 l .28 1 l .28 0",
	"2": "OV .56 a .28 .71 .27 .29 160 -38 l 0 0 l .56 0",
	"3": "OO .54 a .265 .75 .235 .25 150 -90 a .265 .255 .275 .255 90 -152",
	"4": "VV .64 m .46 0 l .46 1 l 0 .3 l .64 .3",
	"5": "OO .56 m .5 1 l .07 1 l .03 .56 a .27 .33 .29 .33 135 -145",
	"6": "OO .58 m .43 1 q 0 .74 0 .32 a .29 .31 .29 .31 180 540",
	"7": "VV .54 m 0 1 l .54 1 l .18 0",
	"8": "OO .56 a .28 .76 .235 .24 -90 270 a .28 .265 .28 .265 90 450",
	"9": "OO .58 m .15 0 q .58 .26 .58 .68 a .29 .69 .29 .31 0 360",
	".": "II 0 m 0 0 l 0 0",
	",": "II .04 m .05 .02 l -.02 -.17",
	":": "II 0 m 0 .06 l 0 .06 m 0 .58 l 0 .58",
	";": "II .04 m .05 .02 l -.02 -.17 m .04 .58 l .04 .58",
	"!": "II 0 m 0 1 l 0 .34 m 0 0 l 0 0",
	"?": "VO .48 a .235 .74 .235 .26 165 -60 q .24 .44 .235 .32 m .235 0 l .235 0",
	"-": "VV .26 m 0 .36 l .26 .36",
	"–": "VV .46 m 0 .36 l .46 .36",
	"—": "VV .8 m 0 .36 l .8 .36",
	"/": "VV .4 m 0 -.08 l .4 1.06",
	"(": "OV .2 m .2 1.12 q -.1 .5 .2 -.14",
	")": "VO .2 m 0 1.12 q .3 .5 0 -.14",
	"[": "IV .18 m .18 1.1 l 0 1.1 l 0 -.14 l .18 -.14",
	"]": "VI .18 m 0 1.1 l .18 1.1 l .18 -.14 l 0 -.14",
	"'": "II 0 m 0 1.04 l 0 .82",
	"\"": "II .2 m 0 1.04 l 0 .82 m .2 1.04 l .2 .82",
	"„": "VV .3 m .07 .02 l 0 -.17 m .3 .02 l .23 -.17",
	"“": "VV .3 m 0 .84 l .07 1.03 m .23 .84 l .3 1.03",
	"”": "VV .3 m .07 1.03 l 0 .84 m .3 1.03 l .23 .84",
	"’": "VV .07 m .07 1.03 l 0 .84",
	"%": "OO .92 a .17 .78 .17 .22 0 360 m .74 1 l .18 0 m .92 .22 a .75 .22 .17 .22 0 360",
	"+": "VV .5 m .25 .12 l .25 .62 m 0 .37 l .5 .37",
	"=": "VV .5 m 0 .24 l .5 .24 m 0 .54 l .5 .54",
	"×": "VV .4 m 0 .17 l .4 .57 m .4 .17 l 0 .57",
	"·": "II 0 m 0 .38 l 0 .38",
	"•": "II 0 m 0 .38 l 0 .38",
	"…": "II .6 m 0 0 l 0 0 m .3 0 l .3 0 m .6 0 l .6 0",
	"&": "OV .7 m .7 0 l .16 .64 q .02 .98 .3 1 q .54 .98 .48 .72 q .42 .58 .14 .42 q -.06 .28 .06 .1 q .2 -.08 .42 .04 q .6 .14 .7 .44",
	"*": "VV .36 m .18 1.02 l .18 .62 m .01 .92 l .35 .72 m .01 .72 l .35 .92",
	"<": "VV .32 m .32 .7 l 0 .38 l .32 .06",
	">": "VV .32 m 0 .7 l .32 .38 l 0 .06",
	"#": "VV .62 m .2 .9 l .12 .1 m .5 .9 l .42 .1 m .02 .64 l .62 .64 m 0 .34 l .6 .34",
	"°": "OO .24 a .12 .9 .12 .12 0 360",
	"_": "VV .5 m 0 -.1 l .5 -.1",
	"→": "VV .7 m 0 .38 l .7 .38 m .43 .66 l .7 .38 l .43 .1",
	"←": "VV .7 m .7 .38 l 0 .38 m .27 .66 l 0 .38 l .27 .1",
	"↑": "VV .54 m .27 0 l .27 .78 m 0 .5 l .27 .78 l .54 .5",
	"↓": "VV .54 m .27 .78 l .27 0 m 0 .28 l .27 0 l .54 .28",
	"✓": "VV .6 m 0 .4 l .2 .14 l .6 .74",
}
const LUFT := {"I": 0.075, "O": 0.05, "V": 0.015} ## Abstand neben den Randformen
const SPACE := 0.34
## Paare, die sonst auseinanderfallen.
const ENGER := {
	"Te": -0.12, "To": -0.12, "Ta": -0.12, "Tö": -0.1, "Tr": -0.08, "Tu": -0.06, "Tä": -0.1, "Ti": -0.03, "T.": -0.14,
	"Ve": -0.06, "Vo": -0.06, "Va": -0.06, "Wa": -0.04, "We": -0.04, "Wo": -0.04, "Wä": -0.04, "Ka": -0.03, "Ke": -0.04, "Ko": -0.04,
	"LT": -0.16, "LV": -0.12, "AT": -0.08, "TA": -0.08, "AV": -0.08, "VA": -0.08, "P.": -0.12, "Fa": -0.05, "Fo": -0.04, "Fi": -0.02,
	"ro": -0.03, "ra": -0.03, "re": -0.03, "ta": -0.02, "te": -0.02, "7.": -0.1, "11": -0.03, "rt": 0.02, "ff": -0.02, "ft": -0.01,
}

static var _cache := {}


## Mittellinien eines Zeichens, y nach oben.
static func strokes(c: String) -> Array:
	if _cache.has(c):
		return _cache[c]
	var out: Array[PackedVector2Array] = []
	if STRICHE.has(c):
		var word: PackedStringArray = (STRICHE[c] as String).split(" ", false)
		var i := 2
		var line := PackedVector2Array()
		while i < word.size():
			var n := PackedFloat32Array()
			var kind := word[i]
			i += 1
			while i < word.size() and not word[i] in ["m", "l", "q", "a"]:
				n.append(word[i].to_float())
				i += 1
			match kind:
				"m":
					if line.size() > 1:
						out.append(line)
					line = PackedVector2Array([Vector2(n[0], n[1])])
				"l":
					line.append(Vector2(n[0], n[1]))
				"q":
					var from := line[line.size() - 1]
					for k in range(1, 13):
						var f := k / 12.0
						line.append(from.lerp(Vector2(n[0], n[1]), f).lerp(Vector2(n[0], n[1]).lerp(Vector2(n[2], n[3]), f), f))
				"a":
					var steps := maxi(int(absf(n[5] - n[4]) / 7.5), 4)
					for k in steps + 1:
						var w := deg_to_rad(lerpf(n[4], n[5], k / float(steps)))
						var at := Vector2(n[0] + cos(w) * n[2], n[1] + sin(w) * n[3])
						if line.is_empty() or line[line.size() - 1].distance_to(at) > 0.004:
							line.append(at)
		if line.size() > 1:
			out.append(line)
	_cache[c] = out
	return out


## x = Luft links, y = Breite bis zur Luft rechts, jeweils ohne die Strichdicke.
static func room(c: String) -> Vector2:
	if not STRICHE.has(c):
		return Vector2(0.0, SPACE)
	var word: PackedStringArray = (STRICHE[c] as String).split(" ", false, 2)
	var left: float = LUFT[word[0][0]]
	return Vector2(left, left + word[1].to_float() + float(LUFT[word[0][1]]))


## Buchstabe als Körper aus Zuckerguss, Mitte unten im Ursprung, Schauseite +Z. Höhe etwa tall.
static func letter(c: String, tall := 1.0, thick := 0.13) -> ArrayMesh:
	var key := "schrift%s_%.2f_%.3f" % [c, tall, thick]
	return Kit.cached(key, func() -> Mesh:
		var all := SurfaceTool.new()
		all.begin(Mesh.PRIMITIVE_TRIANGLES)
		var s := tall / (1.0 + 2.0 * thick)
		var half := room(c).y * 0.5 - room(c).x
		for line: PackedVector2Array in strokes(c):
			var points := PackedVector3Array()
			for q in line:
				points.append(Vector3(q.x - half, q.y + thick, 0) * s)
			var dot := points.size() == 2 and points[0].distance_to(points[1]) < 0.01
			if dot:
				all.append_from(Kit.sphere(thick * s * 1.12), 0, Transform3D(Basis.IDENTITY, points[0]))
				continue
			var ring := points[0].distance_to(points[points.size() - 1]) < 0.01 * s
			if ring:
				points.remove_at(points.size() - 1)
			all.append_from(Kit.tube(points, thick * s, 14, ring), 0, Transform3D.IDENTITY)
			if not ring:
				for end: Vector3 in [points[0], points[points.size() - 1]]:
					all.append_from(Kit.sphere(thick * s), 0, Transform3D(Basis.IDENTITY, end))
		return all.commit()) as ArrayMesh


## Ein Wort als Reihe von Buchstaben-Körpern, mittig. look siehe Kit.candy. Gibt die Buchstaben zurück.
static func word(parent: Node3D, text: String, tall: float, tint: Color, look := {}, thick := 0.13) -> Array[MeshInstance3D]:
	var s := tall / (1.0 + 2.0 * thick)
	var out: Array[MeshInstance3D] = []
	var x := 0.0
	var spots := PackedFloat32Array()
	for i in text.length():
		var wide := room(text[i]).y + 2.0 * thick
		if i > 0:
			x += float(ENGER.get(text.substr(i - 1, 2), 0.0))
		spots.append(x + wide * 0.5)
		x += wide
	for i in text.length():
		if STRICHE.has(text[i]):
			out.append(Kit.candy(parent, letter(text[i], tall, thick), tint, Vector3((spots[i] - x * 0.5) * s, 0, 0), look))
	return out
