#!/usr/bin/env python3
"""An original, very quiet ambient bed, made from sine waves: slow chords, a soft low note and a few distant bells.
It sits about 28 dB below the voice and rises a little in the pauses. Writes audio/music.wav (stereo, already ducked)."""
import json, wave
import numpy as np
from common import AUDIO
SR = 48000; BAR = 12.0; R = np.random.default_rng(1687)               # 1687: Newton's Principia
CH = [[38, 57, 62, 65, 69], [34, 58, 62, 65, 72], [41, 57, 60, 65, 69], [36, 55, 60, 64, 67], [38, 57, 60, 65, 72], [43, 58, 62, 65, 70], [34, 53, 58, 62, 69], [45, 57, 61, 64, 69]]
f = lambda m: 440*2**((m-69)/12)
def loop():
    n = int(len(CH)*BAR*SR); out = np.zeros((2, n), np.float32); L = int(BAR*1.7*SR); t = np.arange(L)/SR; env = np.clip(t/4, 0, 1)**1.5*np.clip((L/SR-t)/6.5, 0, 1)**1.5
    for i, c in enumerate(CH):
        at = (int(i*BAR*SR) + np.arange(L)) % n
        for j, m in enumerate(c):
            for side in (0, 1):
                s = sum(a*np.sin(2*np.pi*f(m)*h*(1+d)*t + R.uniform(0, 6.28)) for h, a in ((1, 1), (2, .22), (3, .06)) for d in (-.0011, .0013))
                out[side][at] += (s*env*(1+.18*np.sin(2*np.pi*t*(.09+.02*j)+side*1.5))*(.8 if j == 0 else .34)).astype(np.float32)
        for _ in range(3):                                                 # bells: chord notes two octaves up
            m = R.choice(c[1:])+24; st = int((i+R.uniform(0, 1))*BAR*SR); k = int(5*SR); b = np.arange(k)/SR; s = np.sin(2*np.pi*f(m)*b)*np.exp(-b*1.3)*np.clip(b/.012, 0, 1)*.16; p = R.uniform(.25, .75); at2 = (st+np.arange(k)) % n
            out[0][at2] += (s*(1-p)).astype(np.float32); out[1][at2] += (s*p).astype(np.float32)
    ir = R.normal(size=(2, 4*SR))*np.exp(-np.arange(4*SR)/SR*1.6)              # a big soft room, wrapped round so the loop has no seam
    for s in (0, 1): F = np.fft.rfft(out[s]); I = np.fft.rfft(np.convolve(ir[s], np.ones(24)/24, "same"), n); w = np.fft.irfft(F*I, n); out[s] = .6*out[s] + .55*w/np.abs(w).max()*np.abs(out[s]).max()
    return out/np.sqrt(np.mean(out**2))
def main():
    T = json.loads((AUDIO/"timings.json").read_text())
    with wave.open(str(AUDIO/"narration.wav")) as w: v = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(np.float32)/32768
    n = len(v); hop = SR//50; pw = np.array([np.mean(v[i:i+hop]**2) for i in range(0, n, hop)]); voice = np.sqrt(np.mean(pw[pw > 1e-5]))
    talk = np.zeros(len(pw))
    for s in T["sentences"]: talk[max(0, int((s["start"]-.35)*50)):int((s["end"]+.55)*50)] = 1
    k = np.hanning(61); talk = np.convolve(np.pad(talk, 30, mode="edge"), k/k.sum(), "valid"); db = -21 + talk*(-28+21); g = voice*10**(db/20)
    gain = np.interp(np.arange(n), np.arange(len(g))*hop, g).astype(np.float32); ts = np.arange(n)/SR; gain *= np.clip(ts/3, 0, 1)*np.clip((n/SR-ts)/3.5, 0, 1); m = loop()
    y = np.stack([np.resize(m[s], n)*gain for s in (0, 1)], 1); assert np.abs(y).max() < .5
    with wave.open(str(AUDIO/"music.wav"), "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((y*32767).astype("<i2").tobytes())
    print(f"music.wav {n/SR:.1f} s, 28 dB below the voice, 21 dB below in the pauses")
if __name__ == "__main__": main()
