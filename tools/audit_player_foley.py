"""Decode shipped contact files; produce measured, attenuation-only audition masters.
No source files are modified. ffmpeg is required. Run from any directory.
"""
import argparse
import array
import json
import math
from pathlib import Path
import subprocess
import sys
import wave

ROOT = Path(__file__).resolve().parents[1]
RATE = 44100
SURFACES = ("grass", "gravel", "wood", "metal", "concrete", "shallow_water")

def decode(path, filters=None):
    command = ["ffmpeg", "-v", "error", "-nostdin", "-i", str(path), "-ac", "1", "-ar", str(RATE)]
    if filters:
        command += ["-af", filters]
    data = array.array("f", subprocess.check_output(command + ["-f", "f32le", "-"]))
    if sys.byteorder != "little":
        data.byteswap()
    if not data or not all(math.isfinite(v) for v in data):
        raise ValueError(f"Invalid decoded audio: {path}")
    return data

def db(value):
    return round(20 * math.log10(max(value, 1e-9)), 3)

def metrics(samples):
    peak = max(map(abs, samples))
    # Loudest 50 ms window is a repeatable contact proxy, not perceptual LUFS.
    window = RATE // 20
    rms = max(math.sqrt(sum(v*v for v in samples[i:i+window]) / len(samples[i:i+window]))
              for i in range(0, len(samples), window))
    threshold = peak * 0.01
    active = [i for i, value in enumerate(samples) if abs(value) > threshold]
    return {"seconds": round(len(samples)/RATE, 4), "peak_dbfs": db(peak),
            "window_rms_dbfs": db(rms), "active_seconds": round((active[-1]-active[0]+1)/RATE,4) if active else 0,
            "clipped_samples": sum(abs(v) >= 1.0 for v in samples)}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    results = []
    for surface in SURFACES:
        for index in range(1,5):
            name = f"{surface}_{index}"
            source = ROOT / "assets/audio/field_foley" / (name + ".ogg")
            raw = decode(source)
            before = metrics(raw)
            if not 0.03 < before["seconds"] < 2 or before["peak_dbfs"] < -60:
                raise ValueError(f"Invalid contact: {name}")
            filtered = decode(source, "highpass=f=70,lowpass=f=10000")
            measured = metrics(filtered)
            gain_db = min(0.0, -9.0-measured["peak_dbfs"], -23.0-measured["window_rms_dbfs"])
            gain = 10**(gain_db/20)
            fade = min(RATE//200, len(filtered)//4)
            mastered = [v*gain*min(1.0,i/max(1,fade),(len(filtered)-1-i)/max(1,fade))
                        for i,v in enumerate(filtered)]
            after = metrics(mastered)
            if after["peak_dbfs"] > -8.95 or after["window_rms_dbfs"] > -22.95 or after["clipped_samples"]:
                raise ValueError(f"Mastering bound failed: {name}")
            pcm = array.array("h", (round(max(-1.0,min(1.0,v))*32767) for v in mastered))
            if sys.byteorder != "little":
                pcm.byteswap()
            with wave.open(str(args.output / (name + ".wav")), "wb") as wav:
                wav.setnchannels(1)
                wav.setsampwidth(2)
                wav.setframerate(RATE)
                wav.writeframes(pcm.tobytes())
            results.append({"clip": name, "before": before, "after": after, "gain_db": round(gain_db,3)})
    (args.output / "metrics.json").write_text(json.dumps(results,indent=2)+"\n", encoding="utf-8")
    print(f"E03_2A_FOLEY_AUDIT: PASS {len(results)} audition masters; no shipped asset overwritten")

if __name__ == "__main__":
    main()
