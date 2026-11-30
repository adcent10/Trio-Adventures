#!/usr/bin/env python3
"""Cave Cable TV: WanGP clips + line wavs -> Cookin' in de Bih and You ARE the Father (.mp4 preview + .ogv)."""
import argparse, glob, math, os, subprocess, sys, wave
import numpy as np

FPS, W, H, SR = 25, 960, 540, 48000
NO_GRAIN = True   # strip film grain by default (~4-6 MB/min OGV); Godot CRT overlay handles scanlines live
ROOT = "/home/claude/tv"
SND = "/home/claude/trio-adventures/godot/assets/sounds"
FONT = "/usr/share/fonts/truetype/google-fonts/Poppins-Bold.ttf"
B = f"{ROOT}/build"
os.makedirs(B, exist_ok=True)


def run(a):
    subprocess.run(a, check=True)


def dur(f):
    return float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", f],
                                capture_output=True, text=True).stdout)


def wav(name, y):
    p = f"{B}/{name}.wav"
    y = np.clip(y, -1, 1)
    st = np.stack([y, y], 1) if y.ndim == 1 else y
    with wave.open(p, "w") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((st * 32767).astype(np.int16).tobytes())
    return p


rng = np.random.default_rng(7)


def applause(secs, amp=0.35):
    n = int(SR * secs); y = np.zeros(n)
    for _ in range(int(secs * 140)):
        s = rng.integers(0, n - 2000); k = np.arange(1500)
        y[s:s + 1500] += rng.standard_normal(1500) * np.exp(-k / rng.uniform(80, 260)) * rng.uniform(0.2, 1)
    env = np.minimum(1, np.arange(n) / (0.25 * SR)) * np.minimum(1, (n - np.arange(n)) / (0.8 * SR))
    return y / (np.abs(y).max() + 1e-9) * amp * env


def alarm(secs):
    t = np.arange(int(SR * secs)) / SR
    gate = (np.mod(t, 0.5) < 0.25).astype(float)
    return 0.16 * np.sign(np.sin(2 * np.pi * 3100 * t)) * gate


FX = f"{ROOT}/sfx"


def load(name):
    p = name if os.path.splitext(name)[1] else f"{FX}/{name}.wav"
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True)
    return np.frombuffer(r.stdout, np.float32).reshape(-1, 2).copy()


def layer(name, parts, secs=None):
    """parts = [(sound, start_s, gain_db)] mixed into one stereo wav."""
    xs = [(load(p) * 10 ** (g / 20), int(t * SR)) for p, t, g in parts]
    n = int(secs * SR) if secs else max(len(x) + o for x, o in xs)
    y = np.zeros((n, 2), np.float32)
    for x, o in xs:
        x = x[:max(0, n - o)]; y[o:o + len(x)] += x
    return wav(name, y)


def smoke_alarm(secs):
    """Real smoke detector: ~3.1 kHz piezo, temporal-3 pattern (3 beeps, pause)."""
    t = np.arange(int(SR * secs)) / SR
    ph = np.mod(t, 3.0)
    gate = ((ph < 0.5) | ((ph > 1.0) & (ph < 1.5)) | ((ph > 2.0) & (ph < 2.5))).astype(float)
    gate = np.convolve(gate, np.ones(96) / 96, "same")
    f = 3150 * (1 + 0.003 * np.sin(2 * np.pi * 9 * t))
    tone = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) + 0.12 * np.sin(2 * np.pi * 3 * f * t)
    return 0.12 * tone * gate


def txt(name, s):
    p = f"{B}/{name}.txt"; open(p, "w").write(s); return p


def lower_third(key, main, sub, color="0x6b1b8a", accent="0xf2c230"):
    fm, fs = txt(f"m_{key}", main), txt(f"s_{key}", sub)
    y = H - 118
    return (f",drawbox=x=0:y={y}:w=iw*0.66:h=70:color={color}@0.9:t=fill"
            f",drawbox=x=0:y={y+70}:w=iw*0.66:h=30:color={accent}@0.95:t=fill"
            f",drawtext=fontfile={FONT}:textfile={fm}:fontsize=38:fontcolor=white:x=26:y={y+12}"
            f",drawtext=fontfile={FONT}:textfile={fs}:fontsize=18:fontcolor=0x1a1030:x=26:y={y+75}")


def encode(o, inputs, fc, n):
    run(["ffmpeg", "-v", "error", "-y", *inputs, "-filter_complex", fc, "-map", "[v]", "-map", "[a]",
         "-frames:v", str(n), "-c:v", "libx264", "-crf", "14", "-preset", "fast", "-pix_fmt", "yuv420p",
         "-c:a", "pcm_s16le", "-ar", str(SR), "-ac", "2", o])


def seg_line(ep, i, clip, line, delay=0.0, tail=0.15, l3="", under=None, under_db=-6, flash=False):
    """One talking clip, frame-exact to its line. under = extra sound mixed underneath (starts at 0)."""
    ad = dur(line) + delay + tail
    n = max(math.ceil(ad * FPS), 1)
    vf = (f"[0:v]fps={FPS},scale={W}:{H}:flags=lanczos,setsar=1,"
          f"tpad=start_mode=clone:start_duration={delay}:stop_mode=clone:stop_duration=3{l3}")
    if flash:
        vf += ",drawbox=x=0:y=0:w=iw:h=ih:color=0xd8b0ff:t=fill:enable='lt(t,0.18)'"
    vf += f",trim=end_frame={n},setpts=PTS-STARTPTS[v]"
    d = int(delay * 1000)
    af = f"[1:a]aresample={SR},aformat=channel_layouts=stereo,adelay={d}|{d},apad,atrim=end={n/FPS:.4f}[d]"
    ins = ["-i", clip, "-i", line]
    if under:
        ins += ["-i", under]
        af += (f";[2:a]aresample={SR},aformat=channel_layouts=stereo,volume={under_db}dB,apad,atrim=end={n/FPS:.4f}[u]"
               f";[d][u]amix=inputs=2:normalize=0[a]")
    else:
        af += ";[d]anull[a]"
    o = f"{B}/{ep}_{i}.mp4"
    encode(o, ins, vf + ";" + af, n)
    return o, n


def seg_still(ep, key, img, secs, sound=None, sound_db=0, zoom=True, l3="", hold_from=None):
    """A still (picture or a clip's last frame) with a slow push-in and a sound."""
    n = round(secs * FPS)
    z = (f"zoompan=z='1+0.0009*on':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d={n}:s={W}x{H}:fps={FPS}"
         if zoom else f"scale={W}:{H}")
    ins = ["-loop", "1", "-framerate", str(FPS), "-i", img]
    vf = f"[0:v]scale={W*2}:{H*2},{z},setsar=1{l3},trim=end_frame={n},setpts=PTS-STARTPTS[v]"
    if sound:
        ins += ["-i", sound]
        af = (f"[1:a]aresample={SR},aformat=channel_layouts=stereo,volume={sound_db}dB,apad,atrim=end={n/FPS:.4f},"
              f"afade=t=out:st={max(0, n/FPS-0.3):.3f}:d=0.3[a]")
    else:
        ins += ["-f", "lavfi", "-i", f"anullsrc=r={SR}:cl=stereo"]
        af = f"[1:a]atrim=end={n/FPS:.4f}[a]"
    o = f"{B}/{ep}_{key}.mp4"
    encode(o, ins, vf + ";" + af, n)
    return o, n


def last_frame(clip, name):
    p = f"{B}/{name}.png"
    run(["ffmpeg", "-v", "error", "-y", "-sseof", "-0.1", "-i", clip, "-frames:v", "1", p])
    return p


def seg_static(ep, key, secs, db=-16):
    n = round(secs * FPS)
    o = f"{B}/{ep}_{key}.mp4"
    encode(o, ["-f", "lavfi", "-i", f"color=c=gray:s={W}x{H}:r={FPS}", "-f", "lavfi", "-i", "anoisesrc=r=48000:c=white:a=0.6"],
           f"[0:v]noise=alls=100:allf=t+u,hue=s=0,eq=contrast=1.6,trim=end_frame={n}[v];"
           f"[1:a]highpass=f=300,lowpass=f=7000,volume={db}dB,aformat=channel_layouts=stereo,atrim=end={n/FPS:.4f}[a]", n)
    return o, n


def seg_title(ep, img, title, sub, secs, sound, color):
    ft, fs = txt(f"t_{ep}", title), txt(f"ts_{ep}", sub)
    n = round(secs * FPS)
    vf = (f"[0:v]scale={W}:{H},boxblur=8:2,eq=brightness=-0.18,setsar=1,"
          f"drawbox=x=0:y=ih/2-78:w=iw:h=132:color={color}@0.88:t=fill,"
          f"drawtext=fontfile={FONT}:textfile={ft}:fontsize=64:fontcolor=white:x=(w-tw)/2:y=h/2-68,"
          f"drawtext=fontfile={FONT}:textfile={fs}:fontsize=22:fontcolor=0xf2c230:x=(w-tw)/2:y=h/2+12,"
          f"fade=t=in:st=0:d=0.25,trim=end_frame={n},setpts=PTS-STARTPTS[v]")
    af = f"[1:a]aresample={SR},aformat=channel_layouts=stereo,apad,atrim=end={n/FPS:.4f}[a]"
    o = f"{B}/{ep}_title.mp4"
    encode(o, ["-loop", "1", "-framerate", str(FPS), "-i", img, "-i", sound], vf + ";" + af, n)
    return o, n


def concat(ep, segs, out_name, beds=()):
    """beds = [(sound, from_seg_index, to_seg_index, gain_db, loop)] laid under the finished cut."""
    starts, t = [], 0
    for _, n in segs:
        starts.append(t / FPS); t += n
    total = t / FPS
    bed = np.zeros((int(total * SR) + SR, 2), np.float32)
    for snd, a, b, g, loop in beds:
        x = load(snd) * 10 ** (g / 20)
        t0, t1 = starts[a], (starts[b] if b < len(starts) else total)
        n = int((t1 - t0) * SR)
        if loop:
            x = np.tile(x, (n // len(x) + 1, 1))
        x = x[:n].copy(); f = min(len(x) // 3, int(0.6 * SR))
        if f:
            x[:f] *= np.linspace(0, 1, f)[:, None]; x[-f:] *= np.linspace(1, 0, f)[:, None]
        o = int(t0 * SR); bed[o:o + len(x)] += x
    bedf = wav(f"{ep}_bed", bed)
    lst = f"{B}/{ep}_list.txt"
    with open(lst, "w") as f:
        for s, _ in segs:
            f.write(f"file '{s}'\n")
    frames = sum(n for _, n in segs)
    raw = f"{B}/{ep}_raw.mkv"
    run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", lst, "-c:v", "copy", "-c:a", "pcm_s16le", raw])
    mp4 = f"{ROOT}/{out_name}_preview.mp4"
    grain_vf = ["-vf", "noise=alls=7:allf=t+u"] if not NO_GRAIN else []
    run(["ffmpeg", "-v", "error", "-y", "-i", raw, "-i", bedf, "-filter_complex",
         "[0:a][1:a]amix=inputs=2:normalize=0:duration=first,loudnorm=I=-16:TP=-1.5[a]", "-map", "0:v", "-map", "[a]",
         *grain_vf, "-c:v", "libx264", "-crf", "20",
         "-preset", "medium", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "160k", mp4])
    ogv = f"{ROOT}/{out_name}.ogv"
    run(["ffmpeg", "-v", "error", "-y", "-i", mp4, "-c:v", "libtheora", "-q:v", "4", "-c:a", "libvorbis", "-q:a", "5", ogv])
    print(ep, f"{frames/FPS:.1f}s", round(os.path.getsize(ogv) / 1e6, 1), "MB ->", ogv)


def S(name):
    return f"{SND}/{name}.ogg"


# ======================================================================= Cookin' in de Bih
def skorn():
    C = lambda i: f"{ROOT}/clips/skorn_{i:02d}.mp4"
    L = lambda i: glob.glob(f"{ROOT}/lines_skorn/{i:02d}_*.wav")[0]
    ALARM = wav("alarm", smoke_alarm(12))
    BURN = layer("burn", [("flame", 0.0, 0), ("crackle", 0.12, -4)])
    CHEW = layer("chew", [("crunch", 0.0, 0), ("crunch", 0.45, -3), (wav("alarm_q", smoke_alarm(3)), 0.0, -10)], 3.0)
    BIG = layer("bigfire", [("flame", 0.0, 2), ("flame", 0.08, -2), ("crackle", 0.1, 0)])
    segs = [seg_static("sk", "in", 0.5),
            seg_title("sk", last_frame(C(1), "sk_first"), "COOKIN' IN DE BIH", "WITH CHEF SKORN", 3.0, S("sting_area"), "0xb3261e")]
    l3 = {1: lower_third("sk1", "CHEF SKORN", "COOKIN' IN DE BIH", "0xb3261e"),
          11: lower_third("sk11", "VIEWER MAIL", "Q: WHAT IF I DON'T WANT IT BURNED?", "0xb3261e")}
    burn = lambda key: seg_line("sk", key, C(3), L(3), delay=0.25, tail=0.45, under=BURN, under_db=-3)
    fire_from = None
    for i in range(1, 16):
        if i == 3:
            segs.append(burn("3")); continue
        under, udb, delay = None, -6, 0.0
        if i == 9:
            under, udb = ALARM, -4                               # the smoke alarm goes off: "that's the applause"
        if i == 10:
            under, udb, delay = CHEW, -2, 0.9                    # chewing charcoal, alarm still going
        if i == 14:
            fire_from = len(segs)
        segs.append(seg_line("sk", str(i), C(i), L(i), delay=delay, l3=l3.get(i, ""), under=under, under_db=udb))
        if i in (7, 11):                                        # the healthy option and the viewer letter: burn it
            segs.append(burn(f"burn{i}"))
    segs.append(seg_still("sk", "cough", last_frame(C(15), "sk_last15"), 1.6, f"{FX}/cough.wav", -1, zoom=False))
    segs.append(seg_line("sk", "16", C(16), L(16), delay=0.15, tail=0.8, under=BIG, under_db=-1))
    segs.append(seg_static("sk", "out", 1.2))
    concat("sk", segs, "tv_cooking",
           beds=[("sizzle", 2, fire_from, -14, True),            # the pan sizzling under the whole show
                 ("crackle", fire_from, len(segs) - 1, -8, True)])  # the kitchen on fire


# ======================================================================= You ARE the Father
def father():
    C = lambda i: f"{ROOT}/clips/father_{i:02d}.mp4"
    L = lambda i: glob.glob(f"{ROOT}/lines_father/{i:02d}_*.wav")[0]
    MAGIC = layer("appear", [("poof1", 0.0, 0), (S("sfx_magic"), 0.05, -4)])
    POOF = layer("poofaway", [("poof1", 0.0, 0), ("poof2", 0.12, -2), (S("sfx_magic"), 0.0, -8)])
    WALK_KING = layer("walk_king", [("cheer_strong", 0.0, 0), (S("sfx_rat_squeak"), 0.9, -6)], 3.0)
    WALK_CHIEF = layer("walk_chief", [("cheer_strong", 0.0, 0), (S("sfx_goblin_cheer"), 0.6, -5)], 3.0)
    P = "0x6b1b8a"
    l3 = {1: lower_third("f1", "DULBERS FRINT", "YOUR HOST", P),
          4: lower_third("f4", "LYKOR", "WANTS TO KNOW WHO HIS DAD IS", P),
          6: lower_third("f6", "SKORN", "HERE FOR THE FREE CHAIRS", P),
          7: lower_third("f7", "CHARIS + BAHGOOTS", "F80 STILL BROKEN", P),
          8: lower_third("f8", "XYLO", "HAS READ ALL OF DELOYE LORE", P),
          22: lower_third("f22", "THE RESULTS", "DNA TEST · 99.9%% ACCURATE", P),
          30: lower_third("f30", "METOCIN MATTIAS", "NOT FROM THIS DIMENSION", P)}
    segs = [seg_static("fa", "in", 0.5),
            seg_title("fa", last_frame(C(1), "fa_first"), "YOU ARE THE FATHER", "WITH DULBERS FRINT", 3.0, S("sting_area"), P)]
    for i in range(1, 46):
        kw = dict(l3=l3.get(i, ""))
        if i == 1:
            kw.update(under=f"{FX}/applause.wav", under_db=-10)
        if i == 30:
            kw.update(delay=0.35, flash=True, under=MAGIC, under_db=-2)
        if i in (23, 24):
            kw.update(tail=0.3)
        if i == 31:
            kw.update(tail=0.2)
        segs.append(seg_line("fa", str(i), C(i), L(i), **kw))
        if i == 12:
            segs.append(seg_still("fa", "king", f"{ROOT}/stills/king_walkon.png", 3.0, WALK_KING, -1,
                                  l3=lower_third("king", "KING NIBSWORTH III", "SUSPECT #1", P)))
        if i == 16:
            segs.append(seg_still("fa", "chief", f"{ROOT}/stills/chief_walkon.png", 3.0, WALK_CHIEF, -1,
                                  l3=lower_third("chief", "CHIEF BOGDRINKER", "SUSPECT #2 · UNEMPLOYED", P)))
        if i in (23, 24):                                        # crowd reacts to each NOT the father
            segs.append(seg_still("fa", f"react{i}", last_frame(C(i), f"fa_last{i}"), 1.8,
                                  f"{FX}/cheer_soft{'' if i == 23 else '2'}.wav", -3, zoom=False))
        if i == 31:                                              # the crowd loses it
            segs.append(seg_still("fa", "cheer", last_frame(C(31), "fa_last31"), 3.2, f"{FX}/cheer_huge.wav", 0))
        if i == 41:                                              # Mattias and Lykor poof away
            segs.append(seg_still("fa", "poof", last_frame(C(41), "fa_last41"), 1.2, POOF, -1, zoom=False))
    segs.append(seg_still("fa", "end", last_frame(C(45), "fa_last45"), 2.2, f"{FX}/cheer_end.wav", -3, zoom=False))
    segs.append(seg_static("fa", "out", 1.2))
    concat("fa", segs, "tv_father", beds=[("crowd_amb", 2, len(segs) - 1, -22, True)])  # live studio room tone


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("which", nargs="*", default=["skorn", "father"])
    ap.add_argument("--no-grain", dest="no_grain", action="store_true", default=True, help="Omit baked film grain (default)")
    ap.add_argument("--grain", dest="no_grain", action="store_false", help="Bake light film grain into the encode")
    args = ap.parse_args()
    NO_GRAIN = args.no_grain
    if "skorn" in args.which or "all" in args.which: skorn()
    if "father" in args.which or "all" in args.which: father()
