"""Compare external Pulse sink captures with original PCM without publishing audio."""
import sys
from pathlib import Path
import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly, correlate
import math
rate,wav=wavfile.read(sys.argv[1])
hz=11025
src=resample_poly(wav.astype(float).mean(axis=1),hz,rate)
for name in sys.argv[2:]:
 print(name)
 def read(path):
  x=np.fromfile(Path(name)/(path+'.raw'),'<i2')
  x=x[:len(x)//2*2].reshape(-1,2)
  print(path, 'seconds',round(len(x)/44100,2),'peak',np.abs(x.astype(float)).max())
  return resample_poly(x.astype(float).mean(axis=1),1,4)
 dst=read('selected')
 other=read('default')
 for stamp in (2,12,24,38,54,62):
  section=src[stamp*hz:(stamp+2)*hz]
  corr=correlate(dst,section,mode='valid',method='fft')
  start=np.argmax(corr)
  coef=np.corrcoef(section,dst[start:start+len(section)])[0,1]
  print('source_s',stamp,'offset_s',round(float(start/hz-stamp),3),'correlation',round(float(coef),5))
