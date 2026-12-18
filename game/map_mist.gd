extends RefCounted
## Opaque, softly mottled fog hides both the terrain and its silhouettes.
const Survey=preload("res://realm_survey.gd")
var previous:=PackedInt32Array()
var texture:ImageTexture

func draw(canvas:Control,area:Rect2,rows:PackedInt32Array):
	if texture==null or previous!=rows:
		var noise:=FastNoiseLite.new()
		noise.seed=1731
		noise.frequency=.037
		var width:=Survey.WIDTH*8
		var height:=Survey.HEIGHT*8
		var img:=Image.create_empty(width,height,false,Image.FORMAT_RGBA8)
		for y in range(height):
			for x in range(width):
				var id:=Vector2i(x>>3,y>>3)
				var n:=noise.get_noise_2d(x,y)
				var c:=Color("#101d2d").lerp(Color("#425971"),.43+.46*n)
				if Survey.seen(rows,id):
					var a:=1.
					for step in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
						var neighbor:Vector2i=id+step
						if neighbor.x<0 or neighbor.x>=Survey.WIDTH or neighbor.y<0 or neighbor.y>=Survey.HEIGHT or Survey.seen(rows,neighbor): continue
						var edge:float=3.5-(float(x%8)-3.5)*step.x-(float(y%8)-3.5)*step.y
						a=minf(a,smoothstep(-.5,3.5,edge+n))
					c.a=1.-a
				img.set_pixel(x,y,c)
		texture=ImageTexture.create_from_image(img)
		previous=rows.duplicate()
	canvas.draw_texture_rect(texture,area,false)
