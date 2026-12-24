#!/usr/bin/env python3
"""Set the loudness, join picture and sound, add subtitles and chapters, then check the finished file (the checks run side by side)."""
import json, re, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from common import AUDIO, ROOT, load
O = ROOT/"output"; OUT = O/"ib-gravitational-fields.mp4"; PIC = O/"picture.mp4"; SRT = ROOT/"subtitles"/"gravitational-fields.srt"
run = lambda *a, check=True: subprocess.run([str(x) for x in a], capture_output=True, text=True, check=check)
LN = "loudnorm=I=-16:TP=-1.5:LRA=11"; last = lambda s: json.loads(re.findall(r"\{[^{}]*\}", s)[-1])
def sound():
    """loudness in two passes: measure, then one constant gain"""
    src = ["-i", AUDIO/"mix.wav"]; m = last(run("ffmpeg", "-hide_banner", *src, "-af", LN+":print_format=json", "-f", "null", "-").stderr)
    fix = f"{LN}:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true"
    run("ffmpeg", "-y", "-v", "error", *src, "-af", fix+",aresample=48000", "-c:a", "aac", "-b:a", "224k", O/"sound.m4a")
def join(cfg, T):
    esc = lambda s: re.sub(r"([=;#\\])", r"\\\1", s); (O/"chapters.txt").write_text(f";FFMETADATA1\ntitle={esc(cfg['title'] + ' | ' + cfg['subtitle'])}\n" + "".join(f"[CHAPTER]\nTIMEBASE=1/1000\nSTART={int(s['start']*1000)}\nEND={int(s['end']*1000)}\ntitle={esc(s['title'])}\n" for s in T["scenes"]))
    run("ffmpeg", "-y", "-v", "error", "-i", PIC, "-i", O/"sound.m4a", "-i", SRT, "-i", O/"chapters.txt", "-map", "0:v", "-map", "1:a", "-map", "2:s", "-map_metadata", "3", "-map_chapters", "3", "-c:v", "copy", "-c:a", "copy", "-c:s", "mov_text", "-metadata:s:s:0", "language=eng", "-metadata:s:a:0", "language=eng", "-disposition:s:0", "0", "-movflags", "+faststart", OUT)
def look(a, b):
    """decode one stretch of the picture: errors, black gaps, still pictures"""
    r = run("ffmpeg", "-hide_banner", "-xerror", "-threads", "1", "-ss", a, "-t", b-a, "-i", OUT, "-map", "0:v", "-vf", "scale=480:-2,blackdetect=d=0.6:pix_th=0.06,freezedetect=n=0.0001:d=8", "-f", "null", "-", check=False)
    return r.returncode, [a+float(x) for x in re.findall(r"black_start:(\S+)", r.stderr)], [a+float(x) for x in re.findall(r"freeze_start: (\S+)", r.stderr)]
def check(cfg, T):
    p = json.loads(run("ffprobe", "-v", "error", "-show_streams", "-show_format", "-show_chapters", "-of", "json", OUT).stdout); st = {s["codec_type"]: s for s in p["streams"]}; v, bad = st["video"], []; D = T["duration"]
    ok = lambda c, s: (print(("ok   " if c else "BAD  ") + s, flush=True), c or bad.append(s)); fps = eval(v["r_frame_rate"]); n = int(v["nb_frames"]); dv, da = float(v["duration"]), float(st["audio"]["duration"])
    ok((v["width"], v["height"]) == (1920, 1080) and v["pix_fmt"] == "yuv420p" and fps == cfg["video"]["fps"], f"picture {v['width']}x{v['height']} {fps:g} fps {v['codec_name']} {v['pix_fmt']}"); ok(n == round(D*fps), f"{n} frames, none missing"); ok(abs(dv-da) < .1 and abs(dv-D) < .1, f"picture {dv:.2f} s, sound {da:.2f} s")
    ok(len(p["chapters"]) == len(T["scenes"]), f"{len(p['chapters'])} chapters"); ok(int(st["subtitle"]["nb_frames"]) > 100, "subtitle track present")
    N = 12; cut = [i*D/N for i in range(N+1)]
    with ThreadPoolExecutor(4) as ex:                                             # the stretches overlap by 9 s, so a still picture across a cut is found as well
        au = ex.submit(run, "ffmpeg", "-hide_banner", "-xerror", "-i", OUT, "-map", "0:a", "-af", "loudnorm=I=-16:TP=-1.5:print_format=json", "-f", "null", "-", check=False); R = list(ex.map(look, cut[:-1], [min(D, x+9) for x in cut[1:]])); a = au.result()
    q = last(a.stderr); ok(a.returncode == 0 and not any(r[0] for r in R), "whole file decodes without errors"); ok(abs(float(q["input_i"])+16) < .7 and float(q["input_tp"]) < -1, f"loudness {q['input_i']} LUFS, highest peak {q['input_tp']} dBTP")
    bl = sorted({round(x, 1) for r in R for x in r[1] if 1.5 < x < D-3}); fr = sorted({round(x, 1) for r in R for x in r[2]}); ok(not bl, f"no black gaps {bl}"); ok(not fr, f"picture never stands still for 8 s {fr}")
    print(f"{OUT.name}: {OUT.stat().st_size/1e6:.0f} MB, {dv/60:.1f} min"); return bool(bad)
def main():
    cfg = load(); T = json.loads((AUDIO/"timings.json").read_text())
    if "--sound" in sys.argv: return sound()
    if "--check" not in sys.argv: sound(); join(cfg, T)
    return check(cfg, T)
if __name__ == "__main__": sys.exit(main())
