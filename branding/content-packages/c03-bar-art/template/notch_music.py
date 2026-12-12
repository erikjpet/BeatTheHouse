# Notch the ~1.6 kHz ringing partials (same list as trailer v8 mix8.py) out of a full-mix audio file.
import sys, subprocess, numpy as np
RING=[1636,3270,4906,5512,6545,7754]; SR=44100
raw=subprocess.run(["ffmpeg","-v","error","-i",sys.argv[1],"-ac","2","-ar",str(SR),"-f","f32le","-"],capture_output=True,check=True).stdout
a=np.frombuffer(raw,np.float32).reshape(-1,2).astype(np.float64)
F=np.fft.rfft(a,axis=0); f=np.fft.rfftfreq(a.shape[0],1/SR); g=np.ones_like(f)
for fc in RING: g*=1-np.exp(-0.5*((f-fc)/(45/2.355))**2)*0.999
y=np.fft.irfft(F*g[:,None],a.shape[0],axis=0).astype(np.float32)
subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(SR),"-ac","2","-i","-","-c:a","pcm_s16le",sys.argv[2]],input=y.tobytes(),check=True)
