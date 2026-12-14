"""Measure every shipped E03 Ogg and UI WAV without changing any asset."""
import argparse
import array
import json
import math
from pathlib import Path
import subprocess
import sys
from audit_player_foley import ROOT, metrics, RATE

def decode_channel(path, channel):
    # Explicit channel selection avoids hiding stereo peaks in a mono sum.
    command = ["ffmpeg", "-v", "error", "-nostdin", "-i", str(path)]
    if channel is not None:
        command += ["-af", f"pan=mono|c0=c{channel}"]
    data = array.array("f", subprocess.check_output(command + ["-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"]))
    if sys.byteorder != "little":
        data.byteswap()
    if not data or not all(math.isfinite(v) for v in data):
        raise ValueError(f"Invalid audio: {path}")
    return metrics(data)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    foley = sorted((ROOT / "assets/audio/field_foley").glob("*.ogg"))
    ui = sorted((ROOT / "assets/ui/audio").glob("*.wav"))
    if len(foley) != 51 or len(ui) != 5:
        raise ValueError(f"Review production bank count: {len(foley)} foley, {len(ui)} UI")
    results = []
    for path in foley + ui:
        channels = int(subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=channels", "-of", "default=noprint_wrappers=1:nokey=1", str(path)], text=True).strip())
        if channels not in (1,2):
            raise ValueError(f"Review channel layout: {path}")
        values = [decode_channel(path, i if channels==2 else None) for i in range(channels)]
        if not 0.02 < values[0]["seconds"] < 120 or max(v["peak_dbfs"] for v in values)<-65:
            raise ValueError(f"Unexpected duration or silent recording: {path}")
        results.append({"path": str(path.relative_to(ROOT)), "channels": channels, "measurements": values,
                        "review_source_peaks": any(v["clipped_samples"] or v["peak_dbfs"]>-1.0 for v in values)})
    receipt = {"source_count": len(results), "source_peak_review": [x["path"] for x in results if x["review_source_peaks"]],
               "note": "Decoded source sample peaks, not true peak, output loudness, or simultaneous mix capture. No source modified.", "assets": results}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(receipt, indent=2)+"\n", encoding="utf-8")
    print(f"E03_5_SOURCE_AUDIT: PASS {len(results)} decoded assets; {len(receipt['source_peak_review'])} source peak reviews")

if __name__ == "__main__":
    main()
