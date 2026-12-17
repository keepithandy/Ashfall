"""Compare raw frame intervals from matched Crossroads walk receipts."""
import argparse
import json
import math
from pathlib import Path
from statistics import median

MATCH = ("engine","renderer","res","vsync","fps_cap","grass_range","msaa","gpu","cpu","mission_phase","benchmark_protocol","fov","display_driver","video_driver","audio_driver","mode")
def metrics(samples):
    if not isinstance(samples,list) or len(samples)<24 or any(
        isinstance(x,bool) or not isinstance(x,(int,float)) or not math.isfinite(x) or x<=0 for x in samples
    ):
        raise ValueError("Invalid or insufficient raw frame intervals")
    values = sorted(samples)
    percentile = lambda q: values[math.ceil(len(values)*q)-1]
    slow = values[-math.ceil(len(values)*0.01):]
    return {"p50":percentile(.5),"p95":percentile(.95),"p99":percentile(.99),
            "max":values[-1],"one_percent_low":1000*len(slow)/sum(slow),
            "hitches":sum(x>50 for x in values),"seconds":sum(values)/1000}

def read_receipts(folder):
    manifest=json.loads((folder/"manifest.json").read_text(encoding="utf-8-sig"))
    runs=manifest.get("runs")
    if not isinstance(runs,int) or runs<3 or runs>5 or manifest.get("tracked_changes") or not manifest.get("revision"):
        raise ValueError("Require 3–5 runs, a known revision and no tracked changes")
    result=[]
    for i in range(1,runs+1):
        receipt=json.loads((folder/f"run-{i}.json").read_text(encoding="utf-8-sig"))
        if any(k not in receipt for k in MATCH):
            raise ValueError("Missing environment metadata")
        settings={k:receipt[k] for k in MATCH}
        if settings["mode"]!="controlled":
            raise ValueError("Guided operator sessions require separate qualitative review; use controlled runs for regression comparison")
        sections={}
        for s in receipt["segments"]:
            name=s["section"]
            if name in sections:
                raise ValueError("Duplicate section")
            if s["frames"]!=len(s["frame_ms"]):
                raise ValueError("Sample count mismatch")
            sections[name]={"route":{k:s.get(k) for k in ("from","to","flashlight","duration_target_seconds")},
                            "metrics":metrics(s["frame_ms"])}
        if not sections:
            raise ValueError("Empty receipt")
        result.append((settings,sections))
    return manifest,result

def compare(a,b):
    ma,ra=a
    mb,rb=b
    if any(ma.get(k)!=mb.get(k) for k in ("resolution","sweep_seconds","normal_audio","grass","msaa_index")):
        raise ValueError("Benchmark manifest settings differ")
    if len(ra)!=len(rb):
        raise ValueError("Run count differs")
    settings,first=ra[0]
    for env,sections in ra+rb:
        if env!=settings or list(sections)!=list(first) or any(sections[k]["route"]!=first[k]["route"] for k in first):
            raise ValueError("Environment or routes differ")
    report={}
    flagged=False
    for name in first:
        def aggregate(runs):
            all_metrics=[s[name]["metrics"] for _,s in runs]
            return {"median_p95":median(m["p95"] for m in all_metrics),
                    "median_p99":median(m["p99"] for m in all_metrics),
                    "worst_ms":max(m["max"] for m in all_metrics),
                    "hitches":sum(m["hitches"] for m in all_metrics),
                    "min_seconds":min(m["seconds"] for m in all_metrics)}
        before,after=aggregate(ra),aggregate(rb)
        reasons=[k+" >10% regression" for k in ("median_p95","median_p99") if after[k]>before[k]*1.1]
        if after["hitches"]>before["hitches"]:
            reasons.append("More >50ms frames")
        flagged=flagged or bool(reasons)
        report[name]={"before":before,"after":after,"flags":reasons}
    return {"baseline":ma["revision"],"candidate":mb["revision"],"settings":settings,
            "sections":report,"regression":flagged,"acceptance":False,
            "note":"Diagnostic comparison only. Requires matched hardware/driver, controlled cold/warm state and full Windows acceptance routes."}

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline",type=Path)
    parser.add_argument("candidate",type=Path)
    args=parser.parse_args()
    try:
        report=compare(read_receipts(args.baseline),read_receipts(args.candidate))
    except (OSError,ValueError,KeyError,TypeError) as exc:
        parser.exit(2,f"Invalid comparison: {exc}\n")
    print(json.dumps(report,indent=2))
    return int(report["regression"])
if __name__=="__main__":
    raise SystemExit(main())
