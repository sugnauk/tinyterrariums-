extends Node2D
var night=0.0
var clock=0.0
func _draw():
	var rng=RandomNumberGenerator.new()
	rng.seed=112
	for y in range(0,438,3):
		var a=float(y)/438
		draw_rect(Rect2(0,y,360,3),Color("111932").lerp(Color("5586a0"),a).lerp(Color("f4af88"),pow(a,5.)).lerp(Color("09132c"),night*.67))
	for i in 155:
		var p=Vector2(rng.randf()*360,rng.randf()*350)
		var c=Color("fff4c9",.53+.37*sin(clock+i))
		draw_rect(Rect2(p,Vector2.ONE*(2 if i%6==0 else 1)),c)
		if i%18==0:
			draw_line(p-Vector2(0,2),p+Vector2(0,3),c,1)
			draw_line(p-Vector2(2,0),p+Vector2(3,0),c,1)
	for r in range(46,13,-3):draw_circle(Vector2(298,174),r,Color("fff4b5",.022))
	draw_circle(Vector2(298,174),14,Color("fff1c1"))
	for j in 3:
		var color=Color(["435977","293d59","182b42"][j]).lerp(Color("090f25"),night*.64)
		for x in range(0,360,3):
			var y=298+j*46+32*sin(.031*x+4*j)+17*sin(.074*x)
			draw_rect(Rect2(x,y,3,445-y),color)
			if x%9==0:
				var h=rng.randf_range(20,70)
				for k in 12:
					var w=k*.019*h*(.72+.28*(k%3))
					draw_rect(Rect2(x-w,y-h+k*h/12,w*2+1,h*.14),color)
	for y in range(431,640):
		draw_rect(Rect2(0,y,360,1),Color("955348").lerp(Color("261c30"),min(1.,(y-431)/133.)))
	for i in 200:
		draw_rect(Rect2(rng.randi_range(-90,360),rng.randi_range(432,580),rng.randi_range(15,134),1),Color("341327",.22))
	for y in [455,495,558]:draw_rect(Rect2(0,y,360,2),Color("29192a",.65))
	draw_set_transform(Vector2(180,461),0,Vector2(1,.29))
	for i in range(174,126,-3):draw_circle(Vector2.ZERO,i,Color("130c24",.113))
