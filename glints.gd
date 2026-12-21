extends Node2D
var game
func _draw():
	var cam=game.cam
	var right=cam.global_basis.x
	var front=Vector3(sin(game.angle),0,cos(game.angle))
	var pitch=game.pitch
	var r=3.03
	var bottom=cam.unproject_position(Vector3.UP*.17)
	var top=cam.unproject_position(Vector3.UP*5.92)
	var w=cam.unproject_position(right*r).x-180
	var bright=Color("dcfcff",.84)
	for side in [-1,1]:
		for k in 12:
			var x=round((w-k)*side)+180
			var c=Color("9feaff",(.62 if k<2 else .27 if k<5 else .115)*(1.-sin(pitch)*.62))
			draw_line(Vector2(x,top.y),Vector2(x,bottom.y),c,1)
		for k in [7,11,18]:
			var x=180+(w-k)*side
			var bias=side*14+k*.8
			for segment in [[.21,.44],[.46,.49],[.7,.83]]:
				var a=lerp(top.y,bottom.y,segment[0])+bias
				var b=lerp(top.y,bottom.y,segment[1])+bias
				if pitch<.81:draw_rect(Rect2(x,a,2 if k==7 else 1,b-a),Color("f2ffff",.68 if k==7 else .34))
		for h in [.11,.62]:
			var p=Vector2(round(180+side*(w-6)),round(lerp(top.y,bottom.y,h)))
			for k in 7:draw_circle(p,10-k,Color("aeeaff",.055))
			draw_line(p-Vector2(4,0),p+Vector2(4,0),bright,1)
			draw_line(p-Vector2(0,7),p+Vector2(0,7),bright,1)
	for o in [top,bottom]:
		for i in 150:
			var t=i*PI/150.
			var q=t+PI/150.
			var c=Color("d6ffff",.56+.37*cos(t*5)) if o==top else Color("affaff",.42)
			draw_line(o+Vector2(cos(t),sin(t)*sin(pitch))*w,o+Vector2(cos(q),sin(q)*sin(pitch))*w,c,1)
	if not game.lid.visible:return
	var last
	for k in 101:
		var a=k*PI/100.
		var h=5.95-.22*abs(sin(a*6))
		var p=cam.unproject_position(right*(3.055*cos(a))+front*(3.055*sin(a))+Vector3.UP*h)
		if last:draw_line(last,p,Color("663731"),1)
		last=p
		if k%4==2:
			for j in 6:draw_circle(p,9-j,Color("ffae39",.072))
			draw_rect(Rect2(p-Vector2(1,1),Vector2(3,4)),Color("ffef9c"))
