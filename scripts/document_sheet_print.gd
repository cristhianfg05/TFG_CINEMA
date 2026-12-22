extends RefCounted

const PRINT_SHADER := preload("res://shaders/document_sheet_print.gdshader")
const INK := "#29384c"
const RED := "#992f3c"
const TEAL := "#20585b"
const GOLD := "#e6ae4f"
const STAR := "M0 -12 L3 -4 12 -4 5 2 7 11 0 6 -7 11 -5 2 -12 -4 -3 -4 Z"
# Pen strokes end 14 units to the right, on the same baseline.
const STROKES := [
	"q10 -13 8 -4 t6 4 ", "c20 -23 -5 -12 7 -1 q3 2 7 1 ",
	"c9 -13 10 -7 4 -3 s5 6 10 3 ", "q8 -8 6 -2 c-7 16 -9 8 8 2 ",
	"q6 -6 8 -3 t6 3 ", "c14 -29 12 -11 3 -6 q-2 11 11 6 ",
]

# Use one opaque print across the wavy sheet and its raised ink. Preserve the
# original edge, folded corner, focus overlay and shared imported materials.
static func apply_to(parts: Array[MeshInstance3D], id: String) -> void:
	var image := Image.new()
	if image.load_svg_from_string(_stationery(id)) != OK:
		push_warning("No se pudo imprimir la hoja %s" % id)
		return
	image.generate_mipmaps()
	var print_material := ShaderMaterial.new()
	print_material.shader = PRINT_SHADER
	print_material.set_shader_parameter("stationery", ImageTexture.create_from_image(image))
	for part in parts:
		for i in part.mesh.get_surface_count():
			var base := part.mesh.surface_get_material(i)
			if base and base.resource_name in ["CC_Document_WarmPaper", "CC_Document_Ink", "CC_Document_BurgundyStamp"]:
				part.set_surface_override_material(i, print_material)


static func _stationery(id: String) -> String:
	var letter := id in ["Doc2", "Doc4", "Doc10", "Doc11", "Doc12"]
	var accent := TEAL if id in ["Doc1", "Doc5", "Doc6", "Doc11"] else RED
	var stock := "#f9e9c6"
	match id:
		"Doc3", "Doc4": stock = "#ffddcd"
		"Doc5", "Doc6": stock = "#e3e7c8"
		"Doc9": stock = "#ffe097"
		"Doc10", "Doc11", "Doc12": stock = "#e4ece6"
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="320" height="432">'
	svg += '<rect width="320" height="432" fill="%s"/>' % stock
	svg += '<path d="M12 12 H246 L308 77 V420 H12 Z" fill="none" stroke="%s" stroke-width="3"/>' % accent
	svg += '<path d="M19 19 H240 M19 19 V413 H302 V76" fill="none" stroke="%s"/>' % accent
	svg += _marquee(accent)
	svg += '<path d="M26 94 H293 M26 99 H293" stroke="%s" stroke-width="2"/>' % accent
	if letter:
		svg += _letter(id)
	else:
		svg += _form(id, accent)
	svg += _stamp(id, accent)
	return svg + '</svg>'


static func _marquee(accent: String) -> String:
	# Hand-lettered so the printed logo needs no fonts at runtime.
	return """
	<path d="M35 41 H54 V32 H214 V41 H233 V75 H214 V84 H54 V75 H35 Z" fill="%s"/>
	<path d="M40 46 H59 V37 H209 V46 H228 V70 H209 V79 H59 V70 H40 Z" fill="none" stroke="%s" stroke-width="2"/>
	<path d="M70 72 V45 H82 Q92 45 87 58 L82 60 H70
	M92 72 L101 45 H104 L113 72 M96 63 H109 M120 45 V71 H135
	M141 72 L150 45 H153 L162 72 M145 63 H158
	M182 51 Q181 44 175 45 Q166 45 167 60 Q167 77 182 69
	M204 45 H190 V71 H204 M190 58 H202" fill="none" stroke="#fff1bd" stroke-width="5" stroke-linejoin="round"/>
	<path d="%s" transform="translate(52 58) scale(.65)" fill="%s"/>
	<path d="%s" transform="translate(216 58) scale(.65)" fill="%s"/>
	""" % [accent, GOLD, STAR, GOLD, STAR, GOLD]


static func _form(id: String, accent: String) -> String:
	var ledger := id == "Doc5"
	var checks := id in ["Doc1", "Doc9"]
	var svg := '<path d="M34 119 H151" stroke="%s" stroke-width="10"/>' % accent
	if ledger:
		svg += '<path d="M33 140 H285 V286 H33 Z M184 140 V286 M242 140 V286" fill="none" stroke="%s" stroke-width="2"/>' % accent
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	for i in (4 if ledger else 5):
		var y := (159 + i * 36) if ledger else (155 + i * 29)
		svg += '<path d="M33 %d h252" stroke="#b09a78" stroke-width="1.5"/>' % (y+15)
		if checks:
			svg += '<rect x="34" y="%d" width="16" height="16" fill="none" stroke="%s" stroke-width="3"/>' % [y-9, accent]
			if i in [0, 1, 3]:
				svg += '<path d="M33 %d l8 7 16 -19" fill="none" stroke="%s" stroke-width="5"/>' % [y-3, RED]
		if ledger:
			svg += '<path d="M196 %d h34 m22 0 h21" stroke="%s" stroke-width="6"/>' % [y, RED if i>2 else INK]
		var x := 65 if checks else 42
		var end := (166 if ledger else 278) - rng.randi_range(0, 42)
		while x < end - 10:
			var width := mini(end-x, rng.randi_range(20, 54))
			svg += '<path d="M%d %d h%d" stroke="%s" stroke-width="6"/>' % [x, y, width, INK]
			x += width + 8
	svg += '<path d="M35 312 h97 m-97 15 h51 m7 0 h61" stroke="%s" stroke-width="5"/>' % INK
	svg += '<path d="M34 386 H168" stroke="%s" stroke-width="2"/>' % accent
	return svg + _signature(id)


static func _letter(id: String) -> String:
	var svg := '<g transform="rotate(-2 160 220)">'
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	for i in 8:
		var y := 123 + 26 * i
		svg += '<path d="M31 %d h254" stroke="#ada599" stroke-width="1.4"/>' % (y+9)
		var x := 39
		var end := 109 if i == 0 else (173 if i in [3, 7] else 281)
		var strokes := ""
		while x < end - 20:
			strokes += "M%d %d " % [x, y]
			for j in rng.randi_range(2, 5):
				if x > end - 13: break
				strokes += STROKES[rng.randi_range(0, STROKES.size()-1)]
				x += 14
			x += rng.randi_range(7,14)
		svg += '<path d="%s" fill="none" stroke="%s" stroke-linecap="round" stroke-width="3.1"/>' % [strokes, INK]
	return svg + '</g>' + _signature(id)


static func _signature(id: String) -> String:
	var pen := "M31 34 Q50 -12 45 31 Q66 -8 60 32 Q71 17 74 28 C91 3 82 40 95 27 Q116 5 101 29 Q114 34 134 18 M32 41 L153 31"
	if id in ["Doc2", "Doc3", "Doc7", "Doc10", "Doc12"]:
		pen = "M62 10 C52 -13 8 49 57 30 C89 -1 76 -7 69 14 Q55 47 82 23 Q91 14 89 26 Q84 39 96 23 Q103 14 105 27 Q121 9 119 28 L143 19 M37 43 L152 32"
	elif id == "Doc4":
		pen = "M61 5 C47 -2 31 16 53 17 C9 27 47 49 69 19 C83 -9 83 11 65 29 Q74 38 86 18 Q75 43 105 20 Q101 34 117 20 L126 28 L147 18 M37 44 L153 33"
	return '<path d="%s" transform="translate(3 343)" stroke="%s" stroke-width="4" fill="none" stroke-linecap="round"/>' % [pen, INK]


static func _stamp(id: String, accent: String) -> String:
	var svg := '<g transform="translate(244 353) rotate(-13)">'
	if id in ["Doc1", "Doc2", "Doc4"]:
		# Elena's favourite seat, like the ticket on the office chalkboard.
		return svg + """
		<path d="M-59 -32 H45 V-9 Q28 0 45 9 V32 H-59 V9 Q-44 0 -59 -9 Z" fill="#aa323b"/>
		<path d="M-41 -25 H35 M-41 25 H35 M-29 -22 V22" stroke="#f4b553" stroke-width="3" stroke-dasharray="5 3"/>
		<path d="M-3 -14 Q-21 -15 -19 6 C-19 18 2 17 -4 4 Q-8 -3 -18 3 M1 0 H10 M29 -10 Q13 -18 15 1 Q15 18 30 10" stroke="#fff1bf" fill="none" stroke-width="5"/>
		</g>"""
	svg += '<circle r="43" fill="none" stroke="%s" stroke-width="5"/><circle r="36" fill="none" stroke="%s" stroke-width="2"/>' % [accent, accent]
	match id:
		"Doc3":
			svg += '<path d="M0 26 C-64 -20 -10 -37 0 -12 C16 -42 56 -17 0 26" fill="%s"/>' % RED
		"Doc7":
			svg += '<path d="M-23 23 V-4 C-23 -37 23 -37 23 -4 V23 L12 14 0 24 -12 14 Z" fill="%s"/><path d="M-9 -9 v11 M9 -9 v11" stroke="#fff3ce" stroke-width="6"/>' % accent
		"Doc8":
			svg += '<path d="M0 -30 L27 17 H-27 Z" fill="%s"/><path d="M0 -14 V3 M0 7 V12" stroke="#fff3ce" stroke-width="6"/>' % RED
		"Doc10":
			svg += '<g transform="rotate(45)" fill="none" stroke="%s" stroke-width="7"><circle cy="-12" r="13"/><path d="M0 0 V29 M0 21 h13 M0 12 h8"/></g>' % RED
		_:
			svg += '<path d="%s" transform="scale(2.4)" fill="%s"/>' % [STAR, accent]
	return svg + '</g>'
