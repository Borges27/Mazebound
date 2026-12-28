"/c/Program Files/Blender Foundation/Blender 4.4/blender.exe" -b --python src/build.py > out/lb 2>&1; grep -E "Error|File|BUILD|TRIS" out/lb
bash src/shots.sh
python - <<'P'
from PIL import Image
a=Image.open('out/s_body.png');b=Image.open('out/s_tail.png');h=700;a=a.resize((a.width*h//a.height,h));b=b.resize((b.width*h//b.height,h));c=Image.new('RGB',(a.width+b.width,h));c.paste(a,(0,0));c.paste(b,(a.width,0));c.save('out/s_all.png')
P
