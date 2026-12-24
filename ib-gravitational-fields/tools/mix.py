#!/usr/bin/env python3
"""Voice + music + effects -> audio/mix.wav. The music steps back while somebody speaks and comes forward between scenes."""
import json, wave
import numpy as np
from common import AUDIO
UNDER, BETWEEN, FX = -16, -10, -5                        # music level against the voice in dB: during speech, in long pauses; trim of the effects
def read(name):
    with wave.open(str(AUDIO/name)) as w: return np.frombuffer(w.readframes(w.getnframes()), "<i2").reshape(-1, w.getnchannels()).astype(np.float32)/32768, w.getframerate()
rms = lambda x: float(np.sqrt((x**2).mean()))
def main():
    T = json.loads((AUDIO/"timings.json").read_text()); (voice, sr), (music, sm), (fx, sf) = read("narration.wav"), read("music.wav"), read("effects.wav"); assert sr == sm == sf; n = len(voice); music, fx = music[:n], fx[:n]
    # where is somebody speaking? (100 values per second)
    m = int(T["duration"]*100)+1; talk = np.zeros(m, bool); S = T["sentences"]
    for s in S: talk[int(s["start"]*100):int(s["end"]*100)+1] = True
    on = np.repeat(talk, sr//100)[:n]; on = np.pad(on, (0, n-len(on))); v = rms(voice[on])
    # a slow leveller: every stretch of music has the same loudness (window 8 s, at most 5 dB either way)
    k = sr//10; q = n//k; e = (music[:q*k]**2).mean(1).reshape(q, k).mean(1); w = np.hanning(81); w /= w.sum(); slow = np.sqrt(np.convolve(np.pad(e, 40, "edge"), w, "valid")); level = np.clip(rms(music[on])/np.maximum(slow, 1e-5), 10**-.25, 10**.25)
    level = np.interp(np.arange(m)/100, (np.arange(q)+.5)/10, level); level[-300:] = level[-300]
    # the target in dB: pauses shorter than 0.8 s are left alone, so that the music does not pump
    g = np.full(m, float(UNDER)); edge = [0]+[x for s in S for x in (s["start"], s["end"])]+[T["duration"]]
    for a, b in zip(edge[::2], edge[1::2]):
        if b-a >= .8: g[int(a*100):int(b*100)] = UNDER+(BETWEEN-UNDER)*min(1, (b-a-.4)/1.2)
    w = np.hanning(91); w /= w.sum(); g = np.convolve(np.pad(g, 45, "edge"), w, "valid"); gain = 10**(g/20)*level*v/rms(music[on])
    # leave room for the consonants: a shallow dip in the music around 2.2 kHz
    f = np.fft.rfftfreq(n, 1/sr); dip = 10**(-5/20*np.exp(-.5*(np.log2(np.maximum(f, 1)/2200)/.9)**2)); music = np.stack([np.fft.irfft(np.fft.rfft(music[:, c])*dip, n) for c in (0, 1)], 1).astype(np.float32)
    bed = music*np.interp(np.arange(n)/sr, np.arange(m)/100, gain).astype(np.float32)[:, None]; x = voice[:, :1]+bed+fx*10**(FX/20); pk = np.abs(x).max(); x *= min(1, .97/pk)
    with wave.open(str(AUDIO/"mix.wav"), "wb") as o: o.setnchannels(2); o.setsampwidth(2); o.setframerate(sr); o.writeframes((x*32767).astype("<i2").tobytes())
    db = lambda a: 20*np.log10(rms(a)/v); print(f"voice {20*np.log10(v):.1f} dB; music against the voice: {db(bed[on]):.1f} dB while speaking, {db(bed[~on]):.1f} dB in the pauses; effects {db(fx[~on]*10**(FX/20)):.1f} dB in the pauses; peak before trim {20*np.log10(pk):.1f} dB")
    for s in T["scenes"]:
        a, b = int(s["start"]*sr), int(s["end"]*sr); o = on[a:b]; d = db(bed[a:b][o]); assert UNDER-4 < d < UNDER+4, (s["id"], d)
if __name__ == "__main__": main()
