#!/usr/bin/env python3
"""Diagnostic only. Infer current smoothing target from the observed release frame.
Production TrialRuntime already has the actual target: use that, not inversion.
No network, live state, gameplay writes, or animation changes.
"""
import hashlib,json,math,sys
from pathlib import Path
TRACE_SHA="b6aa2cfd3aed12b1d6b4aaac4c5d6a292e54905f3bccf116aae433ccf91399bf"
def phase_delta(a,b):return (a-b+math.pi)%(2*math.pi)-math.pi
def sub(a,b):return [x-y for x,y in zip(a,b)]
def lerp(a,b,w):return [x+(y-x)*w for x,y in zip(a,b)]
def estimate(prefix,fps):
    if len(prefix)<2:return None
    prev,now=prefix[-2:]
    if now["dir"]!=[0,0] or prev["dir"]==[0,0]:return None
    # Conservative forward-only eligibility; any changed travel heading means
    # this initial experiment requires a pivot/retarget solver instead.
    moving=[r for r in prefix[:-1] if r["dir"]!=[0,0]]
    if not moving or any(r["dir"]!=moving[0]["dir"] for r in moving):return None
    if max(abs(phase_delta(r["yaw"],now["yaw"])) for r in moving)>.001:return None
    if math.dist(prev["p"],now["p"])>4:return None
    dt=now["t"]-prev["t"]
    if not (0<dt<1/14):return None
    alpha=min(1,14*dt)
    # No future data; algebraic inversion of pinned root lerp.
    target=lerp(prev["p"],now["p"],1/alpha)
    distance=sum(math.dist(a["p"],b["p"]) for a,b in zip(prefix,prefix[1:]))
    elapsed=distance/5.6
    if elapsed<.2:return None
    return {"phase":(.5+(elapsed-.2)/.6)%1,"root":now["p"],"target":target,
            "tail_m":math.dist(now["p"],target),"alpha":alpha,
            "entry_t":now["t"],"fps":fps}
def predict(plan,dt,root):
    return lerp(root,plan["target"],min(1,dt*14))
def main():
    path=Path(sys.argv[1]);out=Path(sys.argv[2])
    assert hashlib.sha256(path.read_bytes()).hexdigest()==TRACE_SHA
    cases=json.loads(path.read_text())["cases"]
    results=[];checks=0;reject=0
    for c in cases:
        rows=c["rows"]
        idx=next(i for i,r in enumerate(rows) if r["dir"]==[0,0] and r["snapshot"]>=c["release"])
        plan=estimate(rows[:idx+1],c["fps"])
        checks+=1
        if c["mode"]=="turn_stop":
            assert plan is None;reject+=1;continue
        assert plan is not None
        # An altered suffix cannot affect entry plan. New input must explicitly
        # invalidate a plan rather than blindly finish the predicted stop.
        mutated=rows[:idx+1]+[{**rows[idx+1],"p":[999,0,999]}]
        assert estimate(mutated[:idx+1],c["fps"])==plan;checks+=1
        p=plan["root"];last=rows[idx]["t"];peak=0;frames=0
        for row in rows[idx+1:]:
            if row["t"]-plan["entry_t"]>.48+1e-9:break
            p=predict(plan,row["t"]-last,p);last=row["t"]
            error=math.dist(p,row["p"]);peak=max(peak,error)
            assert error<.00001
            assert row["dir"]==[0,0]
            checks+=2;frames+=1
        results.append({"release":c["release"],"fps":c["fps"],"drop":c["drop"],"first_observed_phase":plan["phase"],
            "predicted_tail_m":plan["tail_m"],"max_replay_error_m":peak,"frames":frames})
    assert len(results)==24 and reject==6
    checks+=1
    report={"status":"conditional fixed-target causal root prediction; not a rig solve or production integration",
            "checks":checks,"straight_cases":len(results),"unsupported_turn_cases_rejected":reject,
            "max_replay_error_m":max(r["max_replay_error_m"] for r in results),
            "tail_m_range":[min(r["predicted_tail_m"] for r in results),max(r["predicted_tail_m"] for r in results)],
            "results":results}
    out.write_text(json.dumps(report,indent=2)+"\n")
    print(json.dumps({k:v for k,v in report.items() if k!="results"}))
if __name__=="__main__":main()
