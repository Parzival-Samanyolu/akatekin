extends "res://scripts/controller.gd"

const INK = Color('19172a')
const PAPER = Color('fff0cb')
const GOLD = Color('ffcb61')
const MINT = Color('7bdfbd')
const ROSE = Color('ff8272')
const COATS = {"kekoreis":"7c2235","debater":"3e7a8c","zehra":"8a4fa0","taxman":"6a5a3a","taxboss":"4a3a2a","suleyman":"e8e4da","giray":"8c1f2f","ethem":"5f7a3a","murad":"3f5f8f","hero":"323449","mayor":"ded0b6","ekojan":"879a5e","rodin":"4c769c","talker":"e5cf99","keko":"ab3c54","halil":"594c89","bilge":"399c91","mehmet":"ba8730","asko":"5a2a8a","gorkem":"6b5b3e","cinar":"3f7a4a","omer":"2f4fa8","aras":"8a5a2a","sarp":"262433","yavuz":"4a6fa5","kagan":"2b3a55"}
const KUMRAL = Color('a8764a')

# When raster is set, everything is painted into that Image instead of the canvas (headless screenshots).
var raster: Image
var _off := Vector2.ZERO
var _scl := Vector2.ONE

func xform(pos:=Vector2.ZERO, scl:=Vector2.ONE):
	_off=pos
	_scl=scl
	if raster==null: draw_set_transform(pos,0,scl)

func box(x,y,w,h,c):
	var r=Rect2(round(x),round(y),round(w),round(h))
	if raster==null:
		draw_rect(r,Color(c))
		return
	var col=Color(c)
	var a=(_off+r.position*_scl).round()
	var b=(_off+r.end*_scl).round()
	var p=Vector2i(mini(a.x,b.x),mini(a.y,b.y)).clamp(Vector2i.ZERO,raster.get_size())
	var q=Vector2i(maxi(a.x,b.x),maxi(a.y,b.y)).clamp(Vector2i.ZERO,raster.get_size())
	if q.x<=p.x or q.y<=p.y: return
	if col.a>=1.0:
		raster.fill_rect(Rect2i(p,q-p),col)
		return
	for yy in range(p.y,q.y):
		for xx in range(p.x,q.x):
			raster.set_pixel(xx,yy,raster.get_pixel(xx,yy).blend(col))

func star(x,y):
	for i in 7:
		var w = [6,4,3,2,1,1,0][i]
		for side in [-1,1]:
			box(x-w,y+i*side,w*2+1,1,GOLD)
	box(x-1,y-1,3,3,PAPER)

# Yavuz, asleep wherever he is. Nobody wakes him.
func sleeper():
	var skin=Color('f6ad79')
	box(-13,-7,24,7,INK)
	box(-12,-6,20,5,'4a6fa5')
	box(-12,-6,20,1,'6b8fc5')
	box(7,-10,9,9,INK)
	box(8,-9,7,7,skin)
	box(8,-10,7,3,'40304a')
	box(10,-5,2,1,INK)
	for i in 3:
		var y=-14-i*6-int(clock*4+i)%3
		var x=14+i*4
		box(x,y,3,1,PAPER)
		box(x+1,y+1,1,1,PAPER)
		box(x,y+2,3,1,PAPER)

# Çınar as a tree: a trunk and a big curly light brown (kumral) crown. scale 2.5 on the pruning screen.
const CURLS = [[0,-44],[-12,-40],[12,-40],[-20,-30],[20,-30],[-8,-30],[8,-30],[-16,-20],[16,-20],[0,-22],[-6,-50],[6,-50]]
func curly_tree(_k):
	box(-4,-22,8,22,'5b3a26')
	box(-3,-22,2,22,'7a5236')
	box(-2,-14,1,1,INK)
	box(1,-14,1,1,INK)
	for c in CURLS: curl(c[0],c[1],1)

# One curly lock of hair: a round blob with a little spiral.
func curl(x,y,k):
	var dark=KUMRAL.darkened(0.35)
	box(x-4*k,y-5*k,8*k,10*k,INK)
	box(x-5*k,y-4*k,10*k,8*k,INK)
	box(x-3*k,y-4*k,6*k,8*k,KUMRAL)
	box(x-4*k,y-3*k,8*k,6*k,KUMRAL)
	box(x-3*k,y-3*k,3*k,2*k,KUMRAL.lightened(0.25))
	box(x-1*k,y-1*k,3*k,1*k,dark)
	box(x+1*k,y-1*k,1*k,3*k,dark)
	box(x-2*k,y+1*k,4*k,1*k,dark)

func actor(id:String, feet:Vector2, zoom=1, direction=Vector2.DOWN, stride=0, bow=false):
	xform(feet.round(),Vector2(zoom,zoom * (0.62 if bow else 1.0)))
	box(-8,-2,16,3,'40203770')
	var file = 'res://art/'+id+'.png'
	if ResourceLoader.exists(file) and raster==null:
		var tex = load(file)
		draw_texture(tex,Vector2(-tex.get_width()/2.0,-tex.get_height()))
	elif id=='star':
		star(0,-12+round(sin(clock*4)*2))
		box(6,-17,1,1,PAPER)
	elif id=='none':
		pass
	elif id=='yavuz':
		sleeper()
	elif id=='cinartree':
		curly_tree(1.0)
	elif id=='aras':
		xform(feet.round(),Vector2(zoom*0.75,zoom*0.75))
		person(id,direction,stride)
	elif id=='stone':
		box(-6,-13,12,13,'3c3a4a')
		box(-5,-14,10,14,'8a8796')
		box(-4,-13,8,1,'b4b1bf')
		for i in 3: box(-3,-10+i*3,6-(i%2)*2,1,'4c4a5c')
	elif id in ['exit','sign','door']:
		var dx = -1 if feet.x < 40 else 1
		if id=='door':
			for i in 5: box(i-2,-6+abs(i-2),1,2,GOLD)
		else:
			box(-2,-14,4,14,'593345')
			box(-8,-17,16,10,INK)
			box(-7,-16,14,8,'a4553a')
			box(-4,-12,9,1,PAPER)
			for i in 3:
				box((4-i)*dx,-12+i,1,1,PAPER)
				box((4-i)*dx,-12-i,1,1,PAPER)
	else:
		person(id,direction,stride)
	xform()

func person(id,dir,walk):
	var cloth=Color(COATS.get(id,'b86345'))
	var shade=cloth.darkened(0.34)
	var guide=id=='ekojan'
	var w=12 if guide else 7
	var skin=Color('f6ad79')
	var shadow=Color('bf6953')
	var back=dir.y<0
	for side in [-1,1]:
		var rise=2 if walk==(1 if side==1 else 2) else 0
		var x=side*(5 if guide else 3)
		box(x-3,-9,6,9-rise,INK)
		box(x-2,-8,4,6-rise,'594b53')
		box(x-2,-2-rise,4,1,'978075')
		box(side*(w-1)-2,-17,5,10-rise,INK)
		box(side*(w-1)-1,-12,3,4-rise,skin)
	box(-w,-18,w*2,6,INK)
	box(-w+1,-19,w*2-2,6,cloth)
	box(-w+3,-17,2*w-6,10,INK)
	box(-w+4,-17,2*w-8,9,shade)
	box(-w+4,-17,2*w-9,7,cloth)
	if guide:
		box(-9,-19,18,1,'bad076')
		box(-2,-9,4,1,GOLD)
		box(-5,-14,10,1,shade)
	if id=='hero':
		box(-6,-20,12,4,'a02a39')
		box(-4,-16,8,1,'ef5748')
		box(-7,-15,2,5,'bc2d46')
	if id=='mayor': box(-1,-17,2,8,INK)
	if id=='taxman' or id=='taxboss':
		box(4,-14,5,6,INK)
		box(5,-13,3,4,PAPER)
	if id=='kekoreis' or id=='taxboss': box(-3,-17,6,1,GOLD)
	if id=='giray':
		box(-w-1,-12,w*2+2,4,shade)
		box(-1,-18,2,10,GOLD)
	var f=int(dir.x)*2
	box(-7,-27,14,9,INK)
	box(-5,-29,10,12,INK)
	box(-6,-28,7,2,'40304a')
	var hair=Color('40304a')
	if id in ['zehra','debater']:
		box(-7,-26,3,11,INK)
		box(4,-26,3,11,INK)
		box(-6,-25,2,9,hair)
		box(4,-25,2,9,hair)
	if id=='zehra': box(-2,-31,5,2,ROSE)
	if id=='ethem': box(-6,-31,13,3,'6b4a2f')
	if id=='taxman' or id=='taxboss':
		var hh=5 if id=='taxboss' else 4
		box(-4,-29-hh,8,hh+1,INK)
		box(-3,-28-hh,6,hh,'b5333f')
		box(2,-29-hh,3,1,INK)
	if id=='giray':
		box(-6,-33,12,4,INK)
		box(-5,-32,10,3,GOLD)
		for i in 3: box(-5+i*4,-35,2,2,GOLD)
		box(-1,-32,2,1,ROSE)
	if id=='hero':
		box(-6,-30,9,3,INK)
		box(-7,-31,2,2,INK)
		box(3,-29,3,5,INK)
	if not back:
		box(f-5,-25,10,7,shadow)
		box(f-5,-25,9,6,skin)
		box(f-4,-19,8,1,skin)
		box(f-1,-26,5,2,INK)
		if id=='hero': box(f,-24,3,1,INK)
		if id=='kekoreis': box(f-4,-23,9,2,INK)
		if id=='suleyman': box(-6,-28,12,1,PAPER)
		if id=='giray': box(f-4,-20,9,3,hair)
		if id=='debater':
			for side2 in [-1,1]: box(f+side2*3-2,-24,5,3,INK)
		for side in [-1,1]:
			var x=f+side*3
			if id=='mayor':
				box(x-2,-24,5,4,INK)
				box(x-1,-23,3,2,skin)
			box(x,-22,1,2,INK)
			if guide: box(x-1,-23,3,1,INK)
		box(f-1,-19,3,1,'874454')
		box(f+2,-20,1,1,'874454')
	if id=='rodin':
		box(-8,-14,16,10,INK)
		box(-7,-13,14,7,'26262b')
		box(-6,-12,3,1,'9aa3a8')
		box(3,-8,2,2,'e2231a')
	if id=='keko' or id=='kekoreis': box(-8,-27,16,2,'e65a47' if id=='keko' else GOLD)
	if id=='suleyman':
		box(w-1,-25,5,7,INK)
		box(w,-24,3,5,'d7f05a')
		box(w+1,-19,1,6,'7a3e32')
	if id=='bilge': box(-2,-15,4,2,PAPER)
	if id=='asko':
		for i in 7: box(-7+i,-29-i*2,14-2*i,2,'3b1d63')
		box(-8,-29,16,2,'3b1d63')
		box(-1,-38,2,2,GOLD)
		box(9,-24,1,24,'7a3e32')
		box(8,-27,3,3,MINT)
	if id=='gorkem':
		if not back:
			for side in [-1,1]: box(f+side*3-2,-23,5,3,INK)
			box(f-1,-22,2,1,INK)
		box(9,-22,1,14,'d9dfe8')
	if id=='cinar':
		box(-8,-31,16,5,KUMRAL)
		for side in [-1,1]:
			box(side*7-2,-28,4,14,KUMRAL)
			box(side*8-1,-17,3,3,KUMRAL)
		for i in 4: box(-7+i*4,-33,3,3,KUMRAL.lightened(0.2))
	if id=='omer':
		box(-4,-33,8,3,'d62839')
		box(-1,-32,2,1,PAPER)
		box(-w+1,-11,w*2-2,3,'f1c84b')
		box(7,-14,4,4,'d62839')
		box(8,-16,1,2,'3f7a4a')
	if id=='aras':
		for i in 5: box(-6+i,-30-i*2,12-2*i,2,'c0392b')
		if not back:
			box(f-4,-20,9,4,'e8e4da')
			box(f-3,-16,7,1,'e8e4da')
	if id=='kagan':
		box(-w+4,-15,2*w-8,2,GOLD)
		box(-w+4,-11,2*w-8,1,GOLD)
		box(-6,-31,12,4,'2b3a55')
		box(-7,-28,14,1,INK)
		box(-15,-1,30,2,ROSE)
		box(14,-3,2,2,ROSE)
		for side in [-1,1]: box(side*11,-20,1,19,'d9dfe8')
	if id=='sarp':
		box(-7,-32,14,7,'262433')
		box(-7,-26,2,8,'262433')
		box(5,-26,2,8,'262433')
		if not back: box(f-5,-21,10,3,'262433')
		box(8,-17,1,7,'d9dfe8')
		box(7,-11,3,2,'7a3e32')

func pine(x,y,h):
	box(x-2,y-h,4,h,'402941')
	for j in 4:
		for i in 6:
			var w=i*2+j
			var yy=y-h+j*(h-16)/4+i*2
			box(x-w,yy,w*2+1,2,'172f40')
			box(x-w,yy,w+2,2,'305957')
			box(x-w,yy,2,2,'639263')

func cottage(x):
	box(x-33,39,66,46,'633744')
	box(x-31,42,62,40,'f3b773')
	for i in 14:
		box(x-24-i,21+i*2,48+i*2,2,'8f3943' if i%3==2 else 'be5042')
	box(x-38,49,76,4,'592739')
	box(x-9,60,18,25,'532f40')
	box(x-7,62,14,21,'804143')
	box(x+4,73,2,2,GOLD)
	for side in [-1,1]:
		var a=x+side*21
		box(a-6,58,12,15,INK)
		for i in 2: box(a-5+i*6,60,4,10,GOLD)
		box(a-6,64,12,1,INK)

func landscape(theme):
	if theme=='palace':
		palace()
		return
	if theme=='court':
		court()
		return
	if theme=='snow':
		snow()
		return
	if theme in ['gamer','house']:
		box(0,0,320,180,'53314b')
		for i in 19: box(i*18,18,17,57,'965451')
		for i in 10: box(0,78+i*10,320,9,'c67a52')
		box(89,91,142,55,'903747')
		for r in [[94,96,132,1],[94,140,132,1],[94,96,1,45],[225,96,1,45]]: box(r[0],r[1],r[2],r[3],GOLD)
		for x in [58,262]:
			box(x-20,28,40,36,INK)
			box(x-17,31,34,30,'f9a05f')
			box(x-1,30,2,32,INK)
			box(x-18,44,36,2,INK)
		box(122,30,76,43,INK)
		if theme=='gamer':
			box(125,33,70,36,'c85486')
			for i in 14: box(125+5*i,60-i*i%19,5,9+i*i%19,'353555')
		else:
			box(137,42,46,18,PAPER)
			box(140,45,40,12,INK)
			box(144,50,32,2,PAPER)
		return
	for i in 9: box(0,i*8,320,8,Color('804c7c').lerp(Color('ffb66a'),i/7.0))
	for i in range(-18,19):
		var r=roundi(sqrt(324-i*i))
		box(233-r,37+i,r*2,1,'ffe39b')
	for j in 2:
		for i in 160:
			var y=roundi(40+12*j+8*sin(i*.12+j*5)+4*cos(i*.31))
			box(2*i,y,2,70-y,'955472' if j==0 else '513f65')
	box(0,61,320,30,'396978')
	for i in 105:
		var x=(i*79+int(clock*5))%320
		box(x,62+i*13%24,i%9+2,1,'f49a65' if abs(x-232)<22 else '69ac9c')
	box(0,83,320,97,'52805a')
	for i in 30: box(i*11,80-i*i%7,12,10,'375f54')
	for i in 160:
		var y=roundi(103+sin(i*.062)*5)
		box(i*2,y,2,34+i*i%5,'d39a60')
	for i in 340:
		var x=i*117%320
		var y=85+i*31%74
		box(x,y,i%4+1,1,'b47a54' if y>104+sin(x*.031)*5 and y<138+sin(x*.031)*5 else '86a755')
	if theme=='town':
		cottage(78)
		cottage(242)
		box(129,58,62,30,'653845')
		for j in 10: box(125+j*7,49,7,15,ROSE if j%2 else PAPER)
		box(126,78,68,9,'af6749')
	elif theme=='bazaar':
		bazaar()
	elif theme=='math':
		for k in 2:
			var x=48+k*232
			box(x-22,44,44,40,'7a4a3a')
			box(x-20,46,40,36,'f3d9a4')
			for i in 3: box(x-14+i*10,52,6,8,'5a3040')
		box(190,36,84,46,'5b3a26')
		box(193,39,78,38,'2f5d4a')
		box(193,77,78,3,'7a5236')
		for i in 3: box(110+i*28,128,18,4,'7a4a3a')
	elif theme=='meadow':
		for i in 90:
			var x=i*53%320
			var y=88+i*29%70
			if y<100 or y>140: box(x,y,2,2,[ROSE,GOLD,PAPER,'c7a0e8'][i%4])
		for x in [3,312]: pine(x,88,60)
		box(196,52,40,30,'4a3550')
		box(198,54,36,12,'3e7a8c')
		for i in 4: box(200+i*9,57,6,1,PAPER)
		box(210,66,12,18,'7a4a3a')
	else:
		for x in [3,22,39,286,312]: pine(x,88+x%8,65+x%9)
		if theme=='road':
			for i in 9: pine(i*31+44,79,42+i*i%21)
		if theme in ['forest','cabin']:
			box(0,0,320,82,'1c2b2e')
			for i in 12: pine(i*27+8,70,50+i*i%17)
			for i in 11: pine(i*29+60-(0 if i>0 else 0),86,48+i*i%13)
			box(0,0,320,180,'10203a40')
			if theme=='cabin':
				cottage(160)
			else:
				box(26,84,18,6,'52805a')
				box(40,93,3,3,'d7f05a')
			for i in 6: box(i*53+30,150-i*7%20,3,2,ROSE)
	for x in [0,317]: pine(x,174,49)

# Gabar dağı: snowy peaks, a ski slope, snowy pines and falling snow.
func snow():
	for i in 9: box(0,i*8,320,8,Color('5a6f9c').lerp(Color('c9d8ee'),i/7.0))
	for k in 5:
		var cx=k*80-10+(k%2)*14
		var top=26+(k%3)*8
		for i in range((80-top)/2):
			box(cx-i*3,top+i*2,i*6+1,2,'f4f8ff' if i<6 else '8a9cc0')
			if i>=6: box(cx-i*3,top+i*2,i*2,2,'7384aa')
	box(0,80,320,100,'e8eef7')
	for i in 30: box(i*11,78-i*i%5,12,6,'dfe7f2')
	for i in 60:
		var x=i*53%320
		var y=86+i*29%80
		box(x,y,3,1,'c5d2e6')
	for x in [10,40,280,308]:
		pine(x,96+x%7,54)
		box(x-6,96+x%7-40,12,2,PAPER)
	for i in 70:
		var x=(i*67+int(clock*12*(1+i%3)))%320
		var y=(i*41+int(clock*20*(1+i%2)))%180
		box(x,y,1,1,PAPER)

func bazaar():
	for k in 3:
		var x=40+k*110
		box(x-30,30,60,58,'7a4a3a')
		box(x-28,32,56,54,'e3b47a')
		for a in 2:
			box(x-20+a*24,50,16,36,'5a3040')
			box(x-18+a*24,46,12,4,'5a3040')
	for k in 4:
		var x=50+k*72
		box(x-20,72,40,16,'6b3a2a')
		for j in 6: box(x-21+j*7,64,7,9,[ROSE,'3e7a8c',GOLD][k%3] if j%2 else PAPER)
		for j in 5: box(x-16+j*7,74,4,3,['d39a60','f49a65',MINT,ROSE,GOLD][(j+k)%5])

func palace():
	box(0,0,320,180,'3a1f2e')
	for i in 16:
		for j in 4: box(i*20+(10 if j%2 else 0),6+j*16,18,14,'4f2838')
	for x in [40,120,200,280]:
		box(x-14,10,28,60,INK)
		box(x-12,12,24,58,'2a3d5c')
		for r in 6: box(x-12+r*2,12+r,24-r*4,1,'3a1f2e')
		box(x-1,20,2,50,GOLD)
	box(0,76,320,104,'8a5a3c')
	for i in 13: box(0,80+i*8,320,1,'6e4630')
	box(0,118,320,22,'a02a39')
	box(0,119,320,1,GOLD)
	box(0,138,320,1,GOLD)
	for x in [26,92,158,224,290]:
		box(x-6,12,12,86,'d9b27a')
		box(x-8,10,16,4,GOLD)
		box(x-8,94,16,6,GOLD)
	box(236,50,32,48,INK)
	box(238,52,28,40,'a02a39')
	box(236,44,32,8,GOLD)
	for i in 3: box(239+i*10,40,4,4,GOLD)
	box(178,86,26,14,INK)
	for i in 4:
		for j in 2: box(179+i*6+(j%2)*3,87+j*6,3,6,PAPER if (i+j)%2==0 else INK)

func court():
	box(0,0,320,180,'2f5d3a')
	for i in 40: box(i*8,8,1,70,'9aa3a8')
	for j in 9: box(0,8+j*8,320,1,'9aa3a8')
	for x in [10,60,120,200,260,310]: pine(x,8,30)
	box(0,78,320,102,'3f8a5a')
	box(30,88,260,74,'4f9d6a')
	for r in [[30,88,260,2],[30,160,260,2],[30,88,2,74],[288,88,2,74],[30,124,260,1],[96,88,1,74],[224,88,1,74]]: box(r[0],r[1],r[2],r[3],PAPER)
	box(158,82,4,84,INK)
	for y in range(84,164,4): box(156,y,8,1,'d9dfe8')
	for x in [40,270]: box(x,150,3,3,'d7f05a')
