# second half of paint.py, on its own so it has the memory to itself: carries the colours past the edges of every piece
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt as edt
ok=np.load('/tmp/look/ok.npy'); idx=edt(~ok,return_distances=False,return_indices=True); flat=(idx[0]*ok.shape[1]+idx[1]).ravel(); del idx
for n,o in (('res','alley_0'),('mk','alley_mask')):
    a=np.load(f'/tmp/look/{n}.npy'); a=a.reshape(-1,3)[flat].reshape(a.shape); m=Image.fromarray(a)
    if n=='mk': m=m.resize((2048,2048),Image.BILINEAR)
    m.save(f'/home/claude/waifu-bowling/characters/{o}.png')
print('saved')
