extends SceneTree
## Bake the approved portrait into a nearest-filtered AnimatedSprite2D resource.

const ROOT := "res://assets/pixel_v2/characters/"
const SOURCE := ROOT + "wandering_merchant_portrait_v2.png"
const SHEET := ROOT + "wandering_merchant_actions.png"
const CELL := Vector2i(76, 66)
const ORIGIN := Vector2i(5, 3)
const FPS := 10
# Signed values describe left/right turns; repeated keys hold a readable pose.
const KEYS := {
	"idle": [0],
	"puzzled": [0,1,2,3,4,4,4,4,3,2,1,0],
	"shy": [0,1,2,3,4,4,4,4,4,3,2,1,0],
	"laugh": [0,1,3,4,2,1,2,4,3,1,0],
	"refuse": [0,-2,-4,-3,0,3,4,2,0],
	"greet": [0,1,2,3,4,3,2,3,4,3,2,1,0],
	"remind": [0,1,2,3,4,4,4,4,3,2,1,0],
	"agree": [0,1,3,4,4,2,1,0],
}

const PALM := ["....hh", "h..hhh", "hhhhhh", ".hhhs.", "..ss.."]
const WAVE := ["..hh..", ".hhhh.", ".hhhh.", "hhhhh.", ".hhhs.", "..ss.."]
const POINT := ["....h.", "....h.", "....h.", ".hhhh.", ".hhhh.", "..ss.."]
var base: Image

func hand(im: Image, pos: Vector2i, shape: Array, flip: bool) -> void:
	for y in shape.size():
		for x in shape[y].length():
			var c: String = shape[y][x]
			if c == ".": continue
			im.set_pixelv(pos + Vector2i(5-x if flip else x, y), Color("#ffb37e") if c == "h" else Color("#d78851"))

func arm(im: Image, side: int, height: int, kind: String) -> void:
	var elbow := ORIGIN + Vector2i(13 if side < 0 else 52, 54)
	var wrist := elbow + Vector2i(side * (2 + height), -2 - 2 * height)
	if kind == "greet" and height == 3: wrist.x += side * 2
	var delta := wrist - elbow
	for i in range(abs(delta.y) + 1):
		var pt := Vector2(elbow).lerp(Vector2(wrist), float(i) / abs(delta.y)).round()
		im.fill_rect(Rect2i(Vector2i(pt) - Vector2i(3,1), Vector2i(7,4)), Color("#9b6535"))
		im.fill_rect(Rect2i(Vector2i(pt) - Vector2i(2,1), Vector2i(5,3)), Color("#dda052"))
	var shape := PALM if kind == "puzzled" else (POINT if kind == "remind" else WAVE)
	hand(im, wrist - Vector2i(3,shape.size()-1), shape, side > 0 if kind == "puzzled" else false)

func pose(kind: String, level: int) -> Image:
	var src := base.duplicate() as Image
	if kind == "shy" and level > 0:
		for x in [22,39]:
			var blush := Color("#fcab79").lerp(Color("#df6860"), level / 4.0)
			src.fill_rect(Rect2i(x,36,4,2), blush)
			src.fill_rect(Rect2i(x+1,35,2,1), blush)
	if kind in ["shy","laugh"] and level >= 2:
		src.fill_rect(Rect2i(36,32,5,3),base.get_pixel(35,32))
		src.fill_rect(Rect2i(37,33,3,1),Color("#65432f"))
		if kind == "laugh":
			src.set_pixel(36,34,Color("#65432f"))
			src.set_pixel(40,34,Color("#65432f"))
	var im := Image.create_empty(CELL.x,CELL.y,false,Image.FORMAT_RGBA8)
	for y in range(-ORIGIN.y,base.get_height()):
		# Fade motion through the neck into the planted coat hem.
		var head := clampf((51.0-y)/9.0,0.0,1.0)
		var turn := maxf(0,1.0-absf(y-35.0)/12.0)
		var dx := roundi(level * head * (0.6+0.55*turn)) if kind == "refuse" else 0
		var dy := 0.0
		match kind:
			"shy","agree": dy = level * head * (0.65 if kind == "shy" else 0.95)
			"laugh":
				var whiskers := maxf(0,1.0-absf(y-41.0)/4.0)
				dy = -level * (0.72*clampf((59.0-y)/16.0,0,1)+0.24*whiskers)
			"puzzled": dy = -level * 0.35 * clampf((59.0-y)/8.0,0,1)
		# An inverse row lookup keeps the neckline continuous as the head moves.
		var sy := y-roundi(dy)
		if sy < 0 or sy >= base.get_height(): continue
		im.blit_rect(src,Rect2i(0,sy,66,1),ORIGIN + Vector2i(dx,y))
	if level > 0 and kind in ["puzzled","greet","remind"]:
		arm(im,-1,level,kind)
		if kind == "puzzled": arm(im,1,level,kind)
	return im

func _initialize() -> void:
	base = Image.load_from_file(ProjectSettings.globalize_path(SOURCE))
	base.resize(66,60,Image.INTERPOLATE_NEAREST)
	var atlas := Image.create_empty(7*CELL.x,KEYS.size()*CELL.y,false,Image.FORMAT_RGBA8)
	var defs := PackedStringArray()
	var animations := PackedStringArray()
	var row := 0
	for kind: String in KEYS:
		var ids := {}
		var frames := PackedStringArray()
		for level: int in KEYS[kind]:
			if not ids.has(level):
				var offset := Vector2i(ids.size(),row) * CELL
				var tile := pose(kind,level)
				atlas.blit_rect(tile,Rect2i(Vector2i.ZERO,CELL),offset)
				var id := "%s_%d" % [kind, ids.size()]
				ids[level] = id
				defs.append('[sub_resource type="AtlasTexture" id="%s"]\natlas = ExtResource("1")\nregion = Rect2(%d,%d,%d,%d)\n' % [id,offset.x,offset.y,CELL.x,CELL.y])
			frames.append('{"duration":1.0,"texture":SubResource("%s")}' % ids[level])
		animations.append('{"name":&"%s","loop":false,"speed":%d,"frames":[%s]}' % [kind,FPS,",".join(frames)])
		row += 1
	assert(atlas.save_png(ProjectSettings.globalize_path(SHEET)) == OK)
	var f := FileAccess.open(ROOT+"wandering_merchant_actions.tres",FileAccess.WRITE)
	f.store_string('[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="%s" id="1"]\n\n%s\n[resource]\nanimations = [%s]\n' % [SHEET,"\n".join(defs),",\n".join(animations)])
	f.close()
	print("Baked ", row, " portrait states.")
	quit()
