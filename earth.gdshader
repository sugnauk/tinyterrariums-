shader_type spatial;
render_mode unshaded,cull_disabled;
global uniform float daylight;
varying vec3 p;
varying vec3 n;
varying vec3 pigment;
void vertex(){p=VERTEX;n=NORMAL;pigment=COLOR.rgb;}
void fragment(){
 float light=dot(normalize(n),normalize(vec3(-.55,.8,.35)));
 float shade=floor(clamp(light*.7+.53,0.,1.)*4.)*.102+.62;
 float contact=1.-.10*step(.87,fract(p.y/.082-.18));
 vec3 tint=mix(vec3(.52,.62,.88),vec3(1.04,1.,.95),daylight);
 ALBEDO=pigment*tint*shade*contact;
}
