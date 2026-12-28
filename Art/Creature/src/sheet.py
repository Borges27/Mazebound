from PIL import Image
import glob
for n in('Walk','Run'):
    c=Image.new('RGB',(6*400,600))
    for r,a in enumerate((-50,0)):
        for i,f in enumerate(sorted(glob.glob(f'out/film/{n}_{a}_*.png'))[:6]):c.paste(Image.open(f).convert('RGB').resize((400,300)),(i*400,r*300))
    c.save(f'out/sheet_{n}.png')
