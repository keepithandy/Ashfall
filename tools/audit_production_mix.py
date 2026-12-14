"""Measure every shipped E03 Ogg and UI WAV without changing any asset."""
import argparse
import array
import json
import math
from pathlib import Path
import subprocess
import sys
import shutil
import wave
from audit_player_foley import ROOT, metrics, RATE, SURFACES

def decode_samples(path, channel):
    # Explicit channel selection avoids hiding stereo peaks in a mono sum.
    command = ["ffmpeg", "-v", "error", "-nostdin", "-i", str(path)]
    if channel is not None:
        command += ["-af", f"pan=mono|c0=c{channel}"]
    data = array.array("f", subprocess.check_output(command + ["-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"]))
    if sys.byteorder != "little":
        data.byteswap()
    if not data or not all(math.isfinite(v) for v in data):
        raise ValueError(f"Invalid audio: {path}")
    return data

def prepare_peak_master(path, samples, before, destination):
    """Shared gain preserves stereo balance; no loop seam or dynamics edits."""
    peak = max(v["peak_dbfs"] for v in before)
    gain_db = min(0.0, -6.0 - peak)
    gain = 10 ** (gain_db / 20)
    channels = len(samples)
    if any(len(s) != len(samples[0]) for s in samples):
        raise ValueError(f"Channel length mismatch: {path}")
    # Quantize only after attenuation of the floating decoder output.
    pcm = array.array("h")
    for frame in zip(*samples):
        pcm.extend(round(value * gain * 32767) for value in frame)
    after = [metrics(array.array("f", (v / 32768.0 for v in pcm[i::channels]))) for i in range(channels)]
    if any(v["peak_dbfs"] > -5.95 or v["clipped_samples"] for v in after):
        raise ValueError(f"Master peak bound failed: {path}")
    if any(a["seconds"] != b["seconds"] for a,b in zip(before,after)):
        raise ValueError(f"Master length changed: {path}")
    target = destination / (path.stem + ".wav")
    if sys.byteorder != "little":
        pcm.byteswap()
    with wave.open(str(target), "wb") as wav:
        wav.setnchannels(channels)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(pcm.tobytes())
    return {"file": target.name, "gain_db": round(gain_db, 3), "channels": channels, "after": after}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--audition-dir", type=Path, help="Write separate source comparisons and peak-safe PCM review copies")
    args = parser.parse_args()
    player_names = {f"{surface}_{index}" for surface in SURFACES for index in range(1,5)}
    audition = []
    if args.audition_dir:
        for group in ("originals", "peak-masters"):
            (args.audition_dir / group).mkdir(parents=True, exist_ok=True)
    foley = sorted((ROOT / "assets/audio/field_foley").glob("*.ogg"))
    ui = sorted((ROOT / "assets/ui/audio").glob("*.wav"))
    if len(foley) != 51 or len(ui) != 5:
        raise ValueError(f"Review production bank count: {len(foley)} foley, {len(ui)} UI")
    results = []
    for path in foley + ui:
        channels = int(subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=channels", "-of", "default=noprint_wrappers=1:nokey=1", str(path)], text=True).strip())
        if channels not in (1,2):
            raise ValueError(f"Review channel layout: {path}")
        samples = [decode_samples(path, i if channels==2 else None) for i in range(channels)]
        values = [metrics(channel) for channel in samples]
        if not 0.02 < values[0]["seconds"] < 120 or max(v["peak_dbfs"] for v in values)<-65:
            raise ValueError(f"Unexpected duration or silent recording: {path}")
        flagged = any(v["clipped_samples"] or v["peak_dbfs"] > -1.0 for v in values)
        results.append({"path": str(path.relative_to(ROOT)), "channels": channels, "measurements": values,
                        "review_source_peaks": flagged})
        if args.audition_dir and (path.stem in player_names or flagged):
            shutil.copyfile(path, args.audition_dir / "originals" / path.name)
            # The 24 existing player masters already have their own stricter EQ/RMS pass.
            if path.stem not in player_names:
                master = prepare_peak_master(path, samples, values, args.audition_dir / "peak-masters")
                audition.append({"source": str(path.relative_to(ROOT)), "before": values, **master})
    receipt = {"source_count": len(results), "source_peak_review": [x["path"] for x in results if x["review_source_peaks"]],
               "note": "Decoded source sample peaks, not true peak, output loudness, or simultaneous mix capture. No source modified.", "assets": results}
    if args.audition_dir:
        expected = {Path(x["path"]).stem for x in results if x["review_source_peaks"]} - player_names
        if {Path(x["source"]).stem for x in audition} != expected:
            raise ValueError("Incomplete non-player peak-review coverage")
        shutil.copyfile(ROOT / "assets/audio/field_foley/CREDITS.txt", args.audition_dir / "CREDITS.txt")
        (args.audition_dir / "peak-masters.json").write_text(json.dumps(audition, indent=2)+"\n", encoding="utf-8")
        print(f"E03_5_PEAK_MASTERS: PASS {len(audition)} non-player review copies; original assets untouched")
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(receipt, indent=2)+"\n", encoding="utf-8")
    print(f"E03_5_SOURCE_AUDIT: PASS {len(results)} decoded assets; {len(receipt['source_peak_review'])} source peak reviews")

if __name__ == "__main__":
    main()
