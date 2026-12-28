B="/c/Program Files/Blender Foundation/Blender 4.4/blender.exe"; f=${F:-out/work.blend}
"$B" -b $f --python src/shot.py -- crop=0,0,1103,827=out/prev.png crop=430,340,750,810=out/c_body.png orbit=-80,10,21,0,2.5,4.2=out/o1.png >out/l1 2>&1 &
"$B" -b $f --python src/shot.py -- crop=420,10,820,420=out/c_tail.png orbit=205,18,21,0,2.5,4.2=out/o2.png >out/l2 2>&1 &
"$B" -b $f --python src/shot.py -- crop=0,270,460,820=out/c_left.png crop=530,515,640,660=out/c_head.png >out/l3 2>&1 &
wait; grep -hi "error\|Traceback" out/l1 out/l2 out/l3
python - <<'P'
from PIL import Image
def side(n,b,o):
    a=Image.open('ref/ref.png').convert('RGB').crop(b);i=Image.open(n).convert('RGB');a=a.resize(i.size,3).point(lambda v:int(255*(v/255)**.75));c=Image.new('RGB',(i.width*2,i.height));c.paste(a,(0,0));c.paste(i,(i.width,0));c.save(o)
side('out/c_body.png',(430,340,750,810),'out/s_body.png');side('out/c_tail.png',(420,10,820,420),'out/s_tail.png');side('out/c_left.png',(0,270,460,820),'out/s_left.png');side('out/c_head.png',(530,515,640,660),'out/s_head.png')
a=Image.open('out/o1.png').convert('RGB');b=Image.open('out/o2.png').convert('RGB');c=Image.new('RGB',(a.width*2,a.height));c.paste(a,(0,0));c.paste(b,(a.width,0));c.save('out/s_orbit.png')
P
