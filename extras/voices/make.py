#!/usr/bin/env python3
"""Records every spoken line in the game that doesn't have a recording yet.

Setup:  pip install kokoro-onnx soundfile, and ffmpeg on the path. Put kokoro-v1.0.onnx and voices-v1.0.bin from
        https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0 in one folder.
Run:    python extras/voices/make.py FOLDER_WITH_THE_MODEL        (from the project folder; add --list to only look)

The voices are Kokoro-82M (Apache License 2.0). Nobody real is being imitated.
"""
import ast, hashlib, os, re, subprocess, sys, tempfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "voice")

# who: voice, speed, pitch (1 is untouched), accent
CAST = {
    "": ("bm_george", 0.94, 1.0, "en-gb"),  # the narrator
    "Nell": ("bf_emma", 0.93, 0.95, "en-gb"),
    "Barnacle Jo": ("am_onyx", 0.95, 0.86, "en-us"),
    "Moss": ("bm_daniel", 0.8, 1.09, "en-gb"),
    "Dr. Fathom": ("bm_fable", 1.1, 1.06, "en-gb"),
    "Keeper 0": ("bm_lewis", 1.05, 1.05, "en-gb"),  # pelican
    "Keeper 1": ("am_fenrir", 0.98, 0.88, "en-us"),  # frog
    "Keeper 2": ("am_michael", 0.94, 0.85, "en-us"),  # bear
    "Keeper 3": ("af_bella", 1.05, 1.0, "en-us"),  # fox
    "Keeper 4": ("am_eric", 0.94, 0.84, "en-us"),  # walrus
    "Keeper 5": ("af_sky", 1.08, 1.12, "en-us"),  # rabbit
    "Keeper 6": ("am_puck", 1.1, 1.06, "en-us"),  # raccoon
    "Keeper 7": ("bf_alice", 0.98, 0.94, "en-gb"),  # the Dive Shop
    "Keeper 8": ("am_onyx", 0.96, 0.92, "en-us"),  # the shipwright beaver
    # On the radio
    "DJ Drift": ("af_nicole", 0.95, 1.0, "en-us"),
    "Rusty Vance": ("am_fenrir", 1.16, 0.95, "en-us"),
    "Auntie Reel": ("bf_isabella", 1.02, 0.97, "en-gb"),
    "Vesper": ("af_kore", 0.9, 0.95, "en-us"),
    "Professor Ink": ("bm_daniel", 0.92, 0.88, "en-gb"),
    "Gil": ("am_puck", 1.12, 0.97, "en-us"),
    "Marjorie": ("bf_lily", 1.0, 1.0, "en-gb"),
    "Dennis": ("am_echo", 1.02, 1.05, "en-us"),
    "Pat": ("af_sarah", 1.04, 0.98, "en-us"),
    "Advert": ("am_michael", 1.22, 1.03, "en-us"),
}


def read(name):
    return open(os.path.join(ROOT, "scripts", name + ".gd"), encoding="utf-8").read()


def table(text, name):
    block = re.search(r"(?ms)^const " + name + r"\b[^=]*= (\[.*?\])$", text)[1]
    return ast.literal_eval(re.sub(r"(?m)^\s*#.*$", "", block))


def lines():
    out = []
    scenes = read("cutscene")
    scenes = scenes[scenes.index("func _write("):scenes.index("func _with(")]
    for row in scenes.split("\n"):
        if '"words"' in row or "first" in row or "second" in row:
            row = row.split('"words":', 1)[-1] if '"words"' in row else row
            row = re.split(r', "(?:cues|cast)":', row)[0]
            for said in re.findall(r'"((?:[^"\\]|\\.)*)"', row):
                if " " in said:
                    out.append(("Nell", said[6:]) if said.startswith("Nell: ") else ("", said))
    kit = read("kit")
    for said in table(kit, "NELL_SAYS") + table(kit, "NELL_DEEP"):
        out.append(("Nell", said))
    folk = table(kit, "FOLK")
    out += [(row[0], row[4]) for row in folk]
    for row in table(kit, "QUESTS"):
        out += [(folk[row[0]][0], row[2]), (folk[row[0]][0], row[3])]
    radio = re.search(r"(?ms)^const RADIO[^=]*= (\{.*?^\})", read("weather"))[1]
    out += [("Nell", said) for said in ast.literal_eval(radio).values()]
    shop = read("shop")
    for i, pair in enumerate(table(shop, "HELLOS")):
        out += [("Keeper %d" % i, said) for said in pair + table(shop, "THANKS")]
    for station in table(read("radio"), "STATIONS"):
        out += [(part[0], part[1]) for part in station[2] if part[0] != "song"]
    return list(dict.fromkeys(out))


def file_for(who, said):
    return hashlib.md5(("%s|%s" % (who, said)).encode()).hexdigest()[:14] + ".ogg"


def main():
    todo = lines()
    wanted = {file_for(*line) for line in todo}
    os.makedirs(OUT, exist_ok=True)
    for old in os.listdir(OUT):
        if old.endswith(".ogg") and old not in wanted:
            os.remove(os.path.join(OUT, old))
    fresh = [line for line in todo if not os.path.exists(os.path.join(OUT, file_for(*line)))]
    print(len(todo), "lines,", len(fresh), "to record")
    if "--list" in sys.argv:
        for who, said in todo:
            print("%-12s %s" % (who or "Narrator", said))
        return
    import soundfile
    from kokoro_onnx import Kokoro
    folder = sys.argv[1]
    model = Kokoro(os.path.join(folder, "kokoro-v1.0.onnx"), os.path.join(folder, "voices-v1.0.bin"))
    for who, said in fresh:
        voice, speed, pitch, accent = CAST[who]
        # Lowering the pitch also slows a recording down, so it's spoken faster first.
        sound, rate = model.create(said.strip(". ") + ("." if said.endswith("...") else said[len(said.rstrip(".!?")):]) if said.startswith("...") or said.endswith("...") else said, voice=voice, speed=speed / pitch, lang=accent)
        with tempfile.NamedTemporaryFile(suffix=".wav") as raw:
            soundfile.write(raw.name, sound, rate)
            trim = "silenceremove=start_periods=1:start_threshold=-48dB:start_silence=0.03"
            shape = f"asetrate={int(rate * pitch)},aresample={rate},{trim},areverse,{trim},areverse,highpass=f=70,loudnorm=I=-17:TP=-2:LRA=7,aresample={rate}"
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw.name, "-af", shape, "-ac", "1", "-c:a", "libvorbis", "-q:a", "3", os.path.join(OUT, file_for(who, said))], check=True)


main()
