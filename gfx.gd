extends Node2D
## HÖG grafik (GL Compatibility, även på Android): gräs, löv, lampor och regn som placeras av GPU:n, PBR-kartor på
## hus, gräs och väg, en damm som speglar trädgården, solstrålar som stegas genom bladverket, bloom och en
## färggradering som följer dygnet. main.gd och art.gd ritar fortfarande allt; här ligger lagren och ljuset.

const Art := preload("res://art.gd")
const MAX_LIGHTS := 12
const SHORE := 161.0                # dammens strandkant
const AXIS := 158.0                 # där spegelbilden vänds
const SQUASH := 3.2                 # hur mycket av trädgården som får plats i dammen
const BULBS := 26
## Dygnet: klockslag, omgivningsljus, sol- eller månljus, solskivans färg, och graderingen (GRADES).
const DAY := [
	[0.0, Color(0.30, 0.34, 0.58), Color(0.14, 0.18, 0.32), Color(0.62, 0.68, 0.95), 3],
	[4.6, Color(0.32, 0.35, 0.58), Color(0.10, 0.12, 0.22), Color(0.62, 0.68, 0.95), 3],
	[6.2, Color(0.56, 0.50, 0.62), Color(0.58, 0.34, 0.22), Color(1.0, 0.62, 0.36), 0],
	[8.5, Color(0.62, 0.64, 0.70), Color(0.62, 0.52, 0.38), Color(1.0, 0.86, 0.58), 0],
	[11.0, Color(0.64, 0.68, 0.74), Color(0.60, 0.57, 0.48), Color(1.0, 0.92, 0.66), 1],
	[15.5, Color(0.64, 0.67, 0.72), Color(0.62, 0.57, 0.45), Color(1.0, 0.90, 0.62), 1],
	[18.6, Color(0.58, 0.50, 0.56), Color(0.74, 0.42, 0.20), Color(1.0, 0.58, 0.24), 2],
	[20.4, Color(0.44, 0.38, 0.56), Color(0.36, 0.17, 0.20), Color(1.0, 0.42, 0.30), 2],
	[21.8, Color(0.32, 0.34, 0.58), Color(0.10, 0.13, 0.25), Color(0.62, 0.68, 0.95), 3],
	[24.0, Color(0.30, 0.34, 0.58), Color(0.14, 0.18, 0.32), Color(0.62, 0.68, 0.95), 3],
]
## Morgon, dag, kväll, natt.
const GRADES := [
	{"shadow": Color(0.02, 0.01, 0.045), "gain": Color(1.04, 1.0, 0.97), "gamma": Color(0.96, 1.0, 0.98)},
	{"shadow": Color(0.0, 0.01, 0.03), "gain": Color(1.02, 1.01, 0.98), "gamma": Color(1.0, 0.97, 1.0)},
	{"shadow": Color(0.04, 0.005, 0.045), "gain": Color(1.07, 0.98, 0.89), "gamma": Color(0.92, 1.02, 1.05)},
	{"shadow": Color(0.0, 0.015, 0.05), "gain": Color(1.0, 1.01, 1.06), "gamma": Color(1.04, 1.0, 0.93)},
]

var g: Node2D                       # main
var high := false
var duel := false
var vps := {}
var mats: Array[ShaderMaterial] = []
var sky_rect: ColorRect
var sea: ColorRect
var ground: ColorRect
var pond: ColorRect
var fog: ColorRect
var post: ColorRect
var light_rect: ColorRect
var ray_rect: ColorRect
var layers: Array[Node2D] = []      # ritas om varje bildruta
var slow: Array[Node2D] = []        # träd och bakgrund i skugg- och spegelkartan: ritas om några gånger per sekund
var statics: Array[Node2D] = []     # ritas om när fönstret eller scenen ändras
var tick := 0
var garden: Array[CanvasItem] = []  # syns bara i trädgården
var occ_front: Node2D
var mirror: Node2D
var grass_back: MultiMeshInstance2D
var grass_front: MultiMeshInstance2D
var crown: MultiMeshInstance2D
var bulbs: MultiMeshInstance2D
var motes: MultiMeshInstance2D
var drops: MultiMeshInstance2D
var actors: ShaderMaterial
var luts: Array[ImageTexture3D] = []
var pos := PackedVector4Array()
var col := PackedVector4Array()
var rings := PackedVector4Array()
var ring_i := 0
var n := 0
var users := {}                     # uniform -> materialen som har den
var field := Vector2.ZERO
var laid_out := Vector4()
var snow := 0.0
var wet := 0.0
var drift := 0.0
var sat := 1.0
var hurt := 0.0
var dip_was := [0.0, 0.0]


func setup(game: Node2D) -> void:
	g = game
	pos.resize(MAX_LIGHTS)
	col.resize(MAX_LIGHTS)
	rings.resize(4)
	_vp("occ", false)
	_vp("light", true)
	_vp("rays", true)
	_vp("mirror", false)
	statics.append(_occluder(_paint_occ_still, Vector3(1, 0, 0)))
	slow.append(_occluder(_paint_occ_back, Vector3(1, 0, 0)))
	occ_front = _occluder(_paint_occ_front, Vector3(0, 1, 0))
	light_rect = _rect("light", vps.light)
	ray_rect = _rect("rays", vps.rays)
	statics.append(_mirror(_paint_mirror_still))
	slow.append(_mirror(_paint_mirror_trees))
	statics.append(_mirror(_paint_mirror_yard))
	mirror = _mirror(_paint_mirror)

	sky_rect = _rect("sky", self)
	layers.append(_layer("", func(c: Node2D) -> void: g.sky.draw_flyers(c)))
	sea = _rect("water", self)
	sea.material.set_shader_parameter("sea", 1.0)
	var far := _layer("leaf", _paint_hills, Vector2(96, 58))
	far.get_meta("mat").set_shader_parameter("haze", 0.28)
	statics.append(far)
	var trees := _layer("leaf", _paint_spruces, Vector2(17, 21))
	trees.get_meta("mat").set_shader_parameter("haze", 0.10)
	slow.append(trees)
	ground = _rect("ground", self)
	_textures(ground.material, "grass")
	ground.material.set_shader_parameter("road_a", load("res://textures/asphalt_a.png"))
	ground.material.set_shader_parameter("road_n", load("res://textures/asphalt_n.png"))
	var wall := _layer("planks", func(c: Node2D) -> void: Art.house_wall(c, false), Vector2(30, 34))
	var roof := _layer("roof", func(c: Node2D) -> void: Art.house_roof(c, Color("#5a5560")), Vector2(28, 30))
	wall.get_meta("mat").set_shader_parameter("snowy", 0.12)
	roof.get_meta("mat").set_shader_parameter("snowy", 1.0)
	statics.append_array([wall, roof])
	statics.append(_layer("round", _paint_fence))
	layers.append(_layer("round", _paint_yard))
	crown = _instances("crown", 900)
	bulbs = _instances("bulbs", BULBS)
	grass_back = _instances("grass", 1000, 4)
	_grass(grass_back, 1000.0, Vector2(150.5, 157.5), Vector2(2.2, 3.6), 0.05)
	var act := _layer("round", _paint_actors)
	act.get_meta("mat").set_shader_parameter("chan", 1.0)
	layers.append(act)
	actors = act.get_meta("mat")
	layers.append(_layer("", _paint_glow))
	pond = _rect("water", self)
	pond.material.set_shader_parameter("mirror_tex", vps.mirror.get_texture())
	grass_front = _instances("grass", 520, 4)
	_grass(grass_front, 520.0, Vector2(159.5, 162.6), Vector2(3.2, 6.0), 0.12)
	fog = _rect("fog", self)
	motes = _instances("motes", 160)
	drops = _instances("drops", 700)
	post = _rect("post", self)
	garden = [wall, roof, crown, bulbs]
	for m in mats:
		m.set_shader_parameter("light_tex", vps.light.get_texture())
		m.set_shader_parameter("occ_tex", vps.occ.get_texture())
		m.set_shader_parameter("ray_tex", vps.rays.get_texture())
		m.set_shader_parameter("noise_tex", load("res://textures/noise.png"))
		m.set_shader_parameter("water_n", load("res://textures/water_n.png"))
	for m: Dictionary in GRADES:
		luts.append(_lut(m))


func _vp(id: String, hdr: bool) -> void:
	var v := SubViewport.new()
	v.use_hdr_2d = hdr
	v.transparent_bg = not hdr
	v.disable_3d = true
	g.add_child(v)
	vps[id] = v


func _mat(shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	mats.append(m)
	return m


func _textures(m: ShaderMaterial, tex: String) -> void:
	for k: String in ["a", "n", "orm"]:
		m.set_shader_parameter("tex_" + k, load("res://textures/%s_%s.png" % [tex, k]))


func _rect(shader: String, parent: Node) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = _mat(shader)
	parent.add_child(r)
	return r


## En duk som main.gd och art.gd ritar på. kind: "" utan ljus, "round" rundade former, annars en PBR-textur.
func _layer(kind: String, painter: Callable, size := Vector2.ONE) -> Node2D:
	var l := Node2D.new()
	if kind != "":
		var m := _mat("lit")
		if kind != "round":
			_textures(m, kind)
			m.set_shader_parameter("grain", 1.0)
			m.set_shader_parameter("tile_size", size)
		l.material = m
		l.set_meta("mat", m)
	l.draw.connect(func() -> void:
		l.draw_set_transform(Vector2(g.ox, 0))
		painter.call(l))
	add_child(l)
	return l


func _mirror(painter: Callable) -> Node2D:
	var l := Node2D.new()
	l.draw.connect(func() -> void:
		l.draw_set_transform(Vector2(g.ox, 0))
		painter.call(l))
	vps.mirror.add_child(l)
	return l


func _occluder(painter: Callable, mask: Vector3) -> Node2D:
	var l := Node2D.new()
	l.material = _mat("occ")
	l.material.set_shader_parameter("mask", mask)
	l.draw.connect(func() -> void:
		l.draw_set_transform(Vector2(g.ox, 0))
		painter.call(l))
	vps.occ.add_child(l)
	return l


## count rutor utan data från processorn: skuggningsprogrammet placerar var och en utifrån INSTANCE_ID.
func _instances(shader: String, count: int, rows := 1) -> MultiMeshInstance2D:
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in rows + 1:
		var y := float(i) / rows
		v.append_array([Vector2(-0.5, y - 0.5), Vector2(0.5, y - 0.5)])
		uv.append_array([Vector2(0, y), Vector2(1, y)])
		if i < rows:
			idx.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform_2d(i, Transform2D.IDENTITY)
	var inst := MultiMeshInstance2D.new()
	inst.multimesh = mm
	inst.material = _mat(shader)
	RenderingServer.canvas_item_set_custom_rect(inst.get_canvas_item(), true, Rect2(-200, -200, 2000, 1000))
	add_child(inst)
	return inst


func _grass(i: MultiMeshInstance2D, count: float, span: Vector2, tall: Vector2, flowers: float) -> void:
	i.material.set_shader_parameter("count", count)
	i.material.set_shader_parameter("span", span)
	i.material.set_shader_parameter("tall", tall)
	i.material.set_shader_parameter("flowers", flowers)


func set_high(on: bool) -> void:
	high = on
	visible = on
	for v: SubViewport in vps.values():
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	laid_out = Vector4()


## Färggraderingen: en mjuk S-kurva, tonade skuggor, och förstärkning och gamma per kanal.
func _lut(m: Dictionary) -> ImageTexture3D:
	var ims: Array[Image] = []
	for b in 17:
		var im := Image.create(17, 17, false, Image.FORMAT_RGB8)
		for y in 17:
			for x in 17:
				var c := Color(x / 16.0, y / 16.0, b / 16.0)
				var o := Color()
				for k in 3:
					var v: float = c[k]
					v = lerpf(v, v * v * (3.0 - 2.0 * v), 0.25)
					o[k] = clampf(pow(v, m.gamma[k]) * m.gain[k] + m.shadow[k] * (1.0 - v), 0.0, 1.0)
				im.set_pixel(x, y, o)
		ims.append(im)
	var tex := ImageTexture3D.new()
	tex.create(Image.FORMAT_RGB8, 17, 17, 17, false, ims)
	return tex


func _set_all(param: String, v: Variant) -> void:
	if not users.has(param):
		users[param] = mats.filter(func(m: ShaderMaterial) -> bool:
			return m.shader.get_shader_uniform_list().any(func(u: Dictionary) -> bool: return u.name == param))
	for m: ShaderMaterial in users[param]:
		m.set_shader_parameter(param, v)


# ================================================================ lagren
func _x0() -> float:
	return -g.ox - 20.0


func _x1() -> float:
	return g.W + g.ox + 20.0


func _paint_hills(c: Node2D) -> void:
	if duel:
		Art.ellipse(c, Vector2(40, 101), 18, 3, Color("#4a6a5a"), 20)      # ön
		Art.duel_hill(c)
	else:
		Art.hills(c, 0.0, 0.0, false, _x0(), _x1())
		c.draw_rect(Rect2(_x0(), 128, _x1() - _x0(), 24), Color("#3e8a4a"))


func _paint_spruces(c: Node2D) -> void:
	if duel:
		Art.duel_trees(c, g.sky.wind, g.t)
	else:
		Art.spruces(c, g.sky.wind, g.t, _x0(), _x1())


func _paint_yard(c: Node2D) -> void:
	var wind: float = g.sky.wind
	if duel:
		Art.duel_house(c, 0.0)
		Art.vehicles(c, g.traffic, 0.0)
		return
	Art.flagpole(c, wind, g.t)


func _paint_fence(c: Node2D) -> void:
	if duel:
		return
	Art.house_trim(c)
	Art.birch(c, Vector2(222, 151), 1.0, 0.0, 0.0, false)
	Art.fence(c, _x1())
	var wire := PackedVector2Array()
	for i in 49:
		wire.append(wire_at(i / 48.0))
	c.draw_polyline(wire, Color("#1c1c20"), 0.4)


## Ljusslingans kurva, samma som i bulbs.gdshader.
func wire_at(u: float) -> Vector2:
	var x := lerpf(80.0, 302.0, u)
	if x < 222.0:
		var k := (x - 80.0) / 142.0
		return Vector2(x, lerpf(97.0, 104.0, k) + 44.0 * k * (1.0 - k))
	var k := (x - 222.0) / 80.0
	return Vector2(x, lerpf(104.0, 92.0, k) + 44.0 * k * (1.0 - k) * 0.7)


func _paint_mats(c: CanvasItem) -> void:
	Art.trampoline(c, g.kid_cx(), 140.0, g._bounce()[1], 0.0)
	if duel:
		Art.trampoline(c, g.RIVAL_X, 140.0, g.rival.dip, 0.0, Color("#ff6ab4"))
		Art.side_fence(c, 164, 9.0, 5, 16.0)


func _paint_actors(c: Node2D) -> void:
	_paint_mats(c)
	g._figures(c)


## Det som lyser av sig självt: fönster, bilarnas lyktor och blixten.
func _paint_glow(c: Node2D) -> void:
	var nt: float = g.sky.night()
	var a := clampf((nt - 0.2) * 2.0, 0.0, 1.0)
	if a > 0.0:
		var warm := Color(1.0, 0.80, 0.36, a)
		if duel:
			for x in [246.0, 252.0]:
				c.draw_rect(Rect2(x, 84, 2, 2), warm)
			for v: Dictionary in g.traffic:
				var y := 121.0 if v.dir > 0 else 125.0
				var half := 9.5 if v.typ == "lastbil" else 5.0
				c.draw_circle(Vector2(v.x + half * v.dir, y), 0.9, Color(1.0, 0.95, 0.7, a))
				c.draw_circle(Vector2(v.x - half * v.dir, y), 0.8, Color(1.0, 0.12, 0.08, a))
		else:
			for wx in [20.0, 54.0]:
				for q: Rect2 in [Rect2(1, 106, 5, 4), Rect2(8, 106, 5, 4), Rect2(1, 111, 5, 5), Rect2(8, 111, 5, 5)]:
					c.draw_rect(Rect2(q.position + Vector2(wx, 0), q.size), warm)
	if g.sky.flash > 0.4 and g.sky.bolt.size() > 1:
		c.draw_polyline(PackedVector2Array(g.sky.bolt), Color(1.0, 0.98, 0.9), 1.4)
		c.draw_polyline(PackedVector2Array(g.sky.bolt), Color(0.7, 0.8, 1.0, 0.35), 4.0)


func _paint_occ_back(c: Node2D) -> void:
	var wind: float = g.sky.wind
	if duel:
		Art.duel_trees(c, wind, g.t)
		Art.vehicles(c, g.traffic, 0.0)
		return
	Art.spruces(c, wind, g.t, _x0(), _x1())
	Art.birch(c, Vector2(222, 151), 1.0, wind, g.t)
	Art.flagpole(c, wind, g.t)


func _paint_occ_still(c: Node2D) -> void:
	if duel:
		Art.duel_house(c, 0.0)
		return
	Art.house_wall(c, false)
	Art.house_roof(c)
	Art.fence(c, _x1())


func _paint_occ_front(c: Node2D) -> void:
	_paint_mats(c)
	g._figures(c)


## Dammens spegelbild: trädgården en gång till, upp och ned och hoptryckt.
func _paint_mirror_still(c: Node2D) -> void:
	if duel:
		c.draw_rect(Rect2(-200, 129, 900, 40), Color("#4f9a3e"))
		return
	Art.hills(c, 0.0, 0.0, false, _x0(), _x1())
	Art.house_wall(c)
	Art.house_roof(c)
	Art.house_trim(c)


func _paint_mirror_trees(c: Node2D) -> void:
	if not duel:
		Art.spruces(c, g.sky.wind, g.t, _x0(), _x1())
		Art.lights(c, g.sky.night())
		Art.birch(c, Vector2(222, 151), 1.0, g.sky.wind, g.t)


func _paint_mirror_yard(c: Node2D) -> void:
	if not duel:
		Art.fence(c, _x1())
		c.draw_rect(Rect2(-200, 150, 900, 20), Color("#4a9a3a"))


func _paint_mirror(c: Node2D) -> void:
	if duel:
		Art.vehicles(c, g.traffic, 0.0)
	_paint_mats(c)
	g._figures(c)


# ================================================================ varje bildruta
func _lay_out() -> void:
	vps.occ.size = Vector2i((field * 2.0).ceil())
	vps.light.size = Vector2i((field * 0.5).ceil())
	vps.rays.size = Vector2i((field * 0.75).ceil())
	vps.mirror.size = Vector2i(ceili(field.x * 2.0), 128)
	vps.occ.canvas_transform = Transform2D.IDENTITY.scaled(Vector2(vps.occ.size) / field)
	light_rect.size = Vector2(vps.light.size)
	ray_rect.size = Vector2(vps.rays.size)
	var kx: float = vps.mirror.size.x / field.x
	var ky: float = vps.mirror.size.y / ((field.y - SHORE) * SQUASH)
	vps.mirror.canvas_transform = Transform2D(Vector2(kx, 0), Vector2(0, -ky), Vector2(0, AXIS * ky))
	for r: ColorRect in [sky_rect, fog, post]:
		r.size = field
	var top := 113.0 if duel else 150.0
	ground.position.y = top
	ground.size = Vector2(field.x, field.y - top)
	sea.position.y = 100.0
	sea.size = Vector2(field.x, 14.0)
	sea.visible = duel
	pond.position.y = SHORE
	pond.size = Vector2(field.x, field.y - SHORE)
	for c in garden:
		c.visible = not duel
	for l in statics:
		l.queue_redraw()
	grass_back.material.set_shader_parameter("span", Vector2(130.5, 157.5) if duel else Vector2(150.5, 157.5))
	grass_back.material.set_shader_parameter("tall", Vector2(1.2, 3.6) if duel else Vector2(2.2, 3.6))
	ground.material.set_shader_parameter("duel", 1.0 if duel else 0.0)
	_set_all("field", field)
	_set_all("ox", g.ox)


func update(dt: float) -> void:
	if not high:
		return
	field = g.vsize()
	duel = g._playing() and g.duel
	var want := Vector4(field.x, field.y, 1.0 if duel else 0.0, 1.0)
	if laid_out != want:
		laid_out = want
		_lay_out()
		tick = 0
	for l in layers:
		l.queue_redraw()
	occ_front.queue_redraw()
	mirror.queue_redraw()
	# en i taget, så att arbetet sprids över bildrutorna
	if tick < slow.size():
		slow[tick].queue_redraw()
	_weather(dt)
	if tick % 4 == 0 or g.sky.flash > 0.0:
		_time_of_day()
	tick = (tick + 1) % 8
	_collect()
	_shadows()
	_rings(dt)
	var crash: bool = g._playing() and g.game.phase == "krasch"
	hurt = lerpf(hurt, 0.45 if crash else 0.0, 1.0 - exp(-6.0 * dt))
	sat = lerpf(sat, 0.7 if crash else 1.08 - g.sky.gloom() * 0.25, 1.0 - exp(-4.0 * dt))
	post.material.set_shader_parameter("hurt", hurt)
	post.material.set_shader_parameter("sat", sat)


func _weather(dt: float) -> void:
	var s = g.sky
	var k := 1.0 - exp(-0.6 * dt)
	snow = lerpf(snow, 1.0 if s.weather == "sno" else 0.0, k)
	wet = lerpf(wet, 1.0 if s.weather in ["regn", "storm"] else 0.0, k)
	drift = fposmod(drift - s.wind * dt * 0.012 - signf(s.wind) * dt * 0.0015, 100.0)
	if tick % 4 == 0:
		_set_all("snow", snow)
		_set_all("wet", wet)
	for i: CanvasItem in [pond, sea, grass_back, grass_front, crown, motes, drops]:
		i.material.set_shader_parameter("wind", s.wind)
	sky_rect.material.set_shader_parameter("drift", drift)
	pond.material.set_shader_parameter("rain", wet)
	crown.material.set_shader_parameter("sway", Art.birch_sway(s.wind, g.t))
	var wide := field.x / 320.0
	drops.material.set_shader_parameter("amount", {"sol": 0.0, "moln": 0.0, "regn": 330.0, "sno": 260.0, "storm": 520.0}[s.weather] * minf(wide, 1.35))
	drops.material.set_shader_parameter("flakes", 1.0 if s.weather == "sno" else 0.0)
	motes.material.set_shader_parameter("dry", 1.0 - maxf(wet, snow))


func _v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


func _time_of_day() -> void:
	var s = g.sky
	var i := 0
	while i < DAY.size() - 2 and s.hour > DAY[i + 1][0]:
		i += 1
	var a: Array = DAY[i]
	var b: Array = DAY[i + 1]
	var k := clampf((s.hour - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var gloom: float = s.gloom()
	var nt: float = s.night()
	# solen och månen tonas ned vid horisonten, där de byter av varandra
	var edge := minf(absf(s.hour - 5.0), absf(s.hour - 21.0))
	var up := smoothstep(0.0, 0.9, edge)
	var amb: Color = (a[1] as Color).lerp(b[1], k)
	var sun: Color = (a[2] as Color).lerp(b[2], k)
	var disc: Color = (a[3] as Color).lerp(b[3], k)
	amb = amb.lerp(Color(0.66, 0.70, 0.78) * lerpf(1.0, 0.5, nt), gloom * 0.8) * (1.0 + s.flash * 0.7)
	amb = amb.lerp(amb * 1.12, snow)
	sun = sun * (up * (1.0 - gloom * 1.25))
	var sky: Array = s.sky_colors()
	var sunp: Vector2 = s.disc_at()
	_set_all("amb", _v3(amb))
	_set_all("sun", _v3(sun))
	_set_all("sunp", sunp)
	_set_all("top", _v3(sky[0]))
	_set_all("hor", _v3(sky[1]))
	_set_all("hazec", _v3((sky[1] as Color).lerp(amb, 0.25)))
	_set_all("disc", _v3(disc))
	_set_all("gloom", gloom)
	_set_all("night", nt)
	sky_rect.material.set_shader_parameter("is_sun", 1.0 if s.is_sun() else 0.0)
	sky_rect.material.set_shader_parameter("flash", s.flash)
	# låg sol ger de tydligaste strålarna
	var low := 1.0 - smoothstep(30.0, 95.0, 110.0 - sunp.y)
	ray_rect.material.set_shader_parameter("beam", _v3(disc * (up * maxf(0.0, 1.0 - gloom * 1.7) * lerpf(0.13 + low * 0.40, 0.24, nt))))
	fog.material.set_shader_parameter("density", 0.10 + nt * 0.07 + wet * 0.06)
	fog.material.set_shader_parameter("mist", 0.30 * smoothstep(4.5, 6.0, s.hour) * smoothstep(9.0, 7.0, s.hour) + 0.10 * wet + 0.08 * nt)
	actors.set_shader_parameter("boost", 1.0 + nt * 0.55)
	bulbs.material.set_shader_parameter("power", _lamps())
	post.material.set_shader_parameter("lut", luts[a[4]])
	post.material.set_shader_parameter("lut_next", luts[b[4]])
	post.material.set_shader_parameter("lut_k", k)


## Hur mycket trädgårdens lampor lyser: på kvällen, och lite när det är mulet.
func _lamps() -> float:
	return clampf(g.sky.night() * 1.6 + maxf(0.0, g.sky.gloom() - 0.4) * 1.4, 0.0, 1.0)


## half: halva konens vinkel, 0 = ljus åt alla håll
func _light(p: Vector2, r: float, c: Color, power: float, half := 0.0, ang := 0.0) -> void:
	if n >= MAX_LIGHTS or power <= 0.01:
		return
	pos[n] = Vector4(p.x + g.ox, p.y, r, half)
	col[n] = Vector4(c.r * power, c.g * power, c.b * power, ang)
	n += 1


func _collect() -> void:
	n = 0
	var lamps := _lamps()
	var warm := Color(1.0, 0.68, 0.32)
	if g._playing() and g.game.perfect_t > 0.0:
		_light(Vector2(g.kid_cx(), 138), 80.0, Color(0.5, 1.0, 0.55), minf(g.game.perfect_t, 0.6))
	if duel:
		_light(Vector2(g.kid_cx(), 128), 80.0, Color(0.45, 0.7, 1.0), lamps * 0.55)
		_light(Vector2(g.RIVAL_X, 128), 80.0, Color(1.0, 0.5, 0.78), lamps * 0.55)
		_light(Vector2(250, 86), 24.0, warm, lamps * 0.5)
		for v: Dictionary in g.traffic:
			var y := 122.0 if v.dir > 0 else 126.0
			_light(Vector2(v.x + 5.0 * v.dir, y), 58.0, Color(1.0, 0.93, 0.7), lamps * 0.9, 0.34, 0.06 if v.dir > 0 else PI - 0.06)
	else:
		for x in [27.0, 61.0]:
			_light(Vector2(x, 111), 74.0, warm, lamps * 0.62)
		for i in 5:
			var c: Color = [Color(1.0, 0.72, 0.42), Color(1.0, 0.55, 0.45), Color(0.65, 0.82, 1.0), Color(1.0, 0.78, 0.45), Color(0.8, 1.0, 0.6)][i]
			_light(wire_at((i + 0.5) / 5.0) + Vector2(0, 2), 88.0, c, lamps * 0.42)
	light_rect.material.set_shader_parameter("lights", pos)
	light_rect.material.set_shader_parameter("cols", col)
	light_rect.material.set_shader_parameter("count", n)


## Mjuka skuggor på gräset: x, y, halva bredden, styrka.
func _shadows() -> void:
	var b := PackedVector4Array([Vector4(g.kid_cx(), 157.5, 48, 0.9)])
	if duel:
		b.append(Vector4(g.RIVAL_X, 157.5, 48, 0.9))
		b.append(Vector4(g.BROR_AT.x, 158, 13, 0.8))
	else:
		b.append(Vector4(45, 151, 42, 0.8))
		b.append(Vector4(222, 151, 20, 0.6))
		if g.state != "titel" and g.state != "val":
			b.append(Vector4(268, 151, 17, 0.8))
	while b.size() < 5:
		b.append(Vector4())
	ground.material.set_shader_parameter("blobs", b)


## En landning på studsmattan får dammen att skälva.
func _rings(dt: float) -> void:
	for i in 4:
		rings[i].z += dt
	var dips := [g._bounce()[1], g.rival.dip if duel else 0.0]
	for i in 2:
		if dips[i] > 2.5 and dip_was[i] <= 2.5:
			rings[ring_i] = Vector4(g.kid_cx() if i == 0 else g.RIVAL_X, 168.0, 0.0, 1.0)
			ring_i = (ring_i + 1) % 4
		dip_was[i] = dips[i]
	pond.material.set_shader_parameter("rings", rings)
