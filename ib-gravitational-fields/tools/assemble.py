#!/usr/bin/env python3
"""Mix voice and music, set the loudness, add subtitles and chapters, then check the finished file."""
import json, re, subprocess, sys
from common import AUDIO, ROOT, load
OUT = ROOT/"output"/"ib-gravitational-fields.mp4"; PIC = ROOT/"output"/"picture.mp4"; SRT = ROOT/"subtitles"/"gravitational-fields.srt"
run = lambda *a: subprocess.run([str(x) for x in a], capture_output=True, text=True, check=True)
LN = "loudnorm=I=-16:TP=-1.5:LRA=11"
def main():
    cfg = load(); T = json.loads((AUDIO/"timings.json").read_text()); mix = "[0:a]pan=stereo|c0=c0|c1=c0[v];[v][1:a]amix=inputs=2:normalize=0[m];[m]"
    inp = ["-i", AUDIO/"narration.wav", "-i", AUDIO/"music.wav"]
    m = json.loads(re.search(r"\{[^{}]*\}\s*$", run("ffmpeg", "-hide_banner", *inp, "-filter_complex", mix+LN+":print_format=json", "-f", "null", "-").stderr)[0])
    fix = f"{LN}:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true"
    run("ffmpeg", "-y", "-v", "error", *inp, "-filter_complex", mix+fix+",aresample=48000", "-c:a", "aac", "-b:a", "192k", ROOT/"output"/"sound.m4a")
    esc = lambda s: re.sub(r"([=;#\\])", r"\\\1", s); meta = f";FFMETADATA1\ntitle={esc(cfg['title'] + ' | ' + cfg['subtitle'])}\n" + "".join(f"[CHAPTER]\nTIMEBASE=1/1000\nSTART={int(s['start']*1000)}\nEND={int(s['end']*1000)}\ntitle={esc(s['title'])}\n" for s in T["scenes"]); (ROOT/"output"/"chapters.txt").write_text(meta)
    run("ffmpeg", "-y", "-v", "error", "-i", PIC, "-i", ROOT/"output"/"sound.m4a", "-i", SRT, "-i", ROOT/"output"/"chapters.txt", "-map", "0:v", "-map", "1:a", "-map", "2:s", "-map_metadata", "3", "-map_chapters", "3", "-c:v", "copy", "-c:a", "copy", "-c:s", "mov_text", "-metadata:s:s:0", "language=eng", "-metadata:s:a:0", "language=eng", "-disposition:s:0", "0", "-movflags", "+faststart", OUT)
    p = json.loads(run("ffprobe", "-v", "error", "-show_streams", "-show_format", "-show_chapters", "-of", "json", OUT).stdout); st = {s["codec_type"]: s for s in p["streams"]}; v, bad = st["video"], []
    ok = lambda c, s: (print(("ok   " if c else "BAD  ") + s), c or bad.append(s)); fps = eval(v["r_frame_rate"]); n = int(v["nb_frames"]); dv, da = float(v["duration"]), float(st["audio"]["duration"])
    ok((v["width"], v["height"]) == (1920, 1080) and v["pix_fmt"] == "yuv420p" and fps == cfg["video"]["fps"], f"picture {v['width']}x{v['height']} {fps:g} fps {v['codec_name']} {v['pix_fmt']}"); ok(n == round(T["duration"]*fps), f"{n} frames, none missing"); ok(abs(dv-da) < .1 and abs(dv-T["duration"]) < .1, f"picture {dv:.2f} s, sound {da:.2f} s")
    ok(len(p["chapters"]) == len(T["scenes"]), f"{len(p['chapters'])} chapters"); ok(int(st["subtitle"]["nb_frames"]) > 100, "subtitle track present")
    r = subprocess.run(["ffmpeg", "-hide_banner", "-xerror", "-i", str(OUT), "-map", "0:v", "-map", "0:a", "-af", "loudnorm=I=-16:TP=-1.5:print_format=json", "-vf", "scale=480:-2,blackdetect=d=0.6:pix_th=0.06,freezedetect=n=0.0001:d=12", "-f", "null", "-"], capture_output=True, text=True); ok(r.returncode == 0, "whole file decodes without errors")
    q = json.loads(re.findall(r"\{[^{}]*\}", r.stderr)[-1]); ok(abs(float(q["input_i"])+16) < .7 and float(q["input_tp"]) < -1, f"loudness {q['input_i']} LUFS, highest peak {q['input_tp']} dBTP"); bl = re.findall(r"black_start:(\S+) black_end:(\S+)", r.stderr); fr = re.findall(r"freeze_start: (\S+)", r.stderr); ok(not [b for b in bl if 1.5 < float(b[0]) < T["duration"]-3], f"no black gaps {bl}"); ok(not fr, f"picture never stands still for 12 s {fr}")
    print(f"{OUT.name}: {OUT.stat().st_size/1e6:.0f} MB, {dv/60:.1f} min"); return bool(bad)
if __name__ == "__main__": sys.exit(main())
