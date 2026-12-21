shader_type spatial;
render_mode unshaded;
global uniform float daylight;
varying vec3 local;
varying float top;
void vertex(){local=VERTEX;top=NORMAL.y;}
float hash(vec2 p){return fract(sin(dot(p,vec2(132.1,45.2)))*439.12);}
void fragment(){
 vec2 p=local.xz;
 float r=length(p);
 float a=atan(p.y,p.x);
 float edge=sin(a*5.)*.03;
 // A thin, bevelled cedar cap with discrete grain bands instead of heavy copper embossing.
 vec3 c=mix(vec3(.26,.17,.15),vec3(.47,.30,.21),.52+edge+.12*hash(vec2(floor(a*18.),0.)));
 if(top>.1){
  float grain=floor((p.x+.075*sin(p.y*3.)+.035*sin(p.y*9.))*31.);
  float speck=hash(vec2(grain,floor(p.y*6.)));
  float tone=floor((.36+hash(vec2(grain,1.))*.34+speck*.16)*5.)/5.;
  c=mix(vec3(.49,.30,.21),vec3(.72,.53,.33),tone);
  if(r>2.87)c=mix(c,vec3(.80,.62,.38),.65);
  if(r>2.71&&r<2.74)c*=.84;
 }
 ALBEDO=c*mix(vec3(.48,.59,.83),vec3(1.),daylight);
}
