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
 float ring=floor(r*10.+.4*sin(5.*a)+.18*cos(a*9.));
 float v=hash(vec2(floor(a*18.),ring));
 vec3 c=mix(vec3(.28,.12,.16),vec3(.57,.26,.19),.3+.22*sin(a*3.)+.35*hash(vec2(floor(a*15.),0.)));
 if(top>.1){
 c=mix(vec3(.57,.29,.25),vec3(.81,.46,.31),v*.6+.2+.14*sin(ring*3.));
 if(r>2.93)c=vec3(.93,.60,.38);
 if(r<.47)c=vec3(.36,.18,.19);
 if(r<.405)c=vec3(.92,.67,.36);
 if(r<.34)c=vec3(.45,.23,.22);
 if(abs(p.x)*.73+abs(p.y)*.52<.105)c=vec3(1.,.8,.46);
 }
 ALBEDO=c*mix(vec3(.48,.59,.83),vec3(1.),daylight);
}
