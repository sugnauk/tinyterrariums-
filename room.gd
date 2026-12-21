extends Node2D
var night=0.0
var clock=0.0
func _draw():
	var rng=RandomNumberGenerator.new()
	rng.seed=2345
	draw_rect(Rect2(0,0,360,640),Color("193238"))
	for y in range(80,430):
		draw_line(Vector2(0,y),Vector2(360,y),Color("26515c").lerp(Color("efb581"),(y-80)/350.0),2)
	for i in 95:
		var x=rng.randf_range(-10,370)
		var y=rng.randf_range(210,390)
		for j in 10:
			draw_circle(Vector2(x+rng.randf_range(-18,18),y+j*10),rng.randf_range(9,22),Color("1a4145",0.19))
	for x in [22,82,269,329]:
		draw_rect(Rect2(x,0,12,430),Color("203337"))
		draw_rect(Rect2(x+12,0,3,430),Color("ab765a"))
	for y in [110,229,410]:
		draw_rect(Rect2(0,y,360,13),Color("213436"))
		draw_rect(Rect2(0,y,360,3),Color("97654b"))
	for side in [0,360]:
		for i in 50:
			draw_circle(Vector2(side+rng.randf_range(-50,50),rng.randf_range(300,438)),rng.randf_range(5,22),Color("163332").lerp(Color("607441"),rng.randf()))
		draw_rect(Rect2(side-34,412,68,47),Color("8e5140"))
		draw_rect(Rect2(side-39,408,78,10),Color("bf7751"))
	for y in range(452,640):
		draw_line(Vector2(0,y),Vector2(360,y),Color("ac6b49").lerp(Color("2f2228"),(y-452)/155.0),2)
	for i in 210:
		draw_rect(Rect2(rng.randi_range(-100,360),rng.randi_range(453,620),rng.randi_range(20,170),2),Color("381526",.14))
	for y in [481,531,604]:
		draw_rect(Rect2(0,y,360,3),Color("301f26",.65))
	draw_rect(Rect2(0,0,360,640),Color("101930",.22+night*.59))
	for i in 19:
		var p=Vector2(i*21,132+33*sin(i*.33))
		draw_line(p,p+Vector2(21,33*(sin((i+1)*.33)-sin(i*.33))),Color("30282a"),2)
		for r in range(24,0,-2):
			draw_circle(p+Vector2(0,5),r,Color("ff9a32",.048))
		draw_circle(p+Vector2(0,5),4,Color("ffe5a1"))
	for i in 64:
		var p=Vector2(fmod(rng.randf()*360+sin(clock+i)*6+360,360),fmod(rng.randf()*400+clock*18,400)+60)
		draw_circle(p,1,Color("ffe8a2",.5))
	draw_set_transform(Vector2(180,473),0,Vector2(1,.28))
	for i in range(175,115,-3):
		draw_circle(Vector2.ZERO,i,Color("160e20",.08))
