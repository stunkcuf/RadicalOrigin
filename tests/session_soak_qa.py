#!/usr/bin/env python3
"""Isolated pinned native TLS session churn/soak; no production credentials or saves.
Up to eight concurrent clients, multiple rounds, exact profile and per-hero map checks.
RSS and CPU sampled from the native authority only; local Linux, not WAN.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"scripts"))
import realm_live as live
import realm_snapshot as cold
from issue_pass import issue
from supplies_live_qa import wait
from trial_qa import isolated_env, digest


def verify_pin(binary,pack,build):
    pin=json.loads((ROOT/f"updates/candidates/{build}.json").read_text())
    pack_sha=hashlib.sha256(pack.read_bytes()).hexdigest()
    native_sha=hashlib.sha256(binary.read_bytes()).hexdigest()
    if (pin["build"]!=build or pin["windows"]["sha256"]!=pack_sha
            or pin["windows"]["bytes"]!=pack.stat().st_size
            or pin["native"]["executableSha256"]!=native_sha):
        raise ValueError(f"Exact {build} client/native pins required")
    return pack_sha,native_sha


def run(binary,pack,output,rounds=3,seconds=30,count=4,build=3066,recovery=None):
    pack_sha,native_sha=verify_pin(binary,pack,build)
    if recovery:
        old_binary,old_pack,old_build=recovery
        verify_pin(old_binary,old_pack,old_build)
        if old_build>=build:raise ValueError("Recovery must be earlier compatible build")
        phases=[("prior",old_binary,old_pack,old_build),
                ("upgrade",binary,pack,build),
                ("cold",binary,pack,build),
                ("recovery",old_binary,old_pack,old_build),
                ("forward",binary,pack,build)]
    else:
        phases=[("cold-"+str(r),binary,pack,build) for r in range(rounds)]
    output.mkdir(parents=True,exist_ok=False)
    started=time.monotonic()
    with tempfile.TemporaryDirectory(prefix="session-soak-") as tmp:
        base=Path(tmp);seed=base/"seed";seed.mkdir()
        names=[f"Soak Hero {i}" for i in range(count)]
        passes=dict(zip(names,issue(seed/cold.POLICY,count)))
        ids={n:hashlib.sha256(hashlib.sha256(("Eldryth/1/"+v).encode()).hexdigest().encode()).hexdigest() for n,v in passes.items()}
        heroes={}
        for i,name in enumerate(names):
            heroes[ids[name]]=dict(name=name,people=i%5,style=i%4,clears=0,ore=0,seal=0,commission_active=False,commissions=2,expeditions=1,atlas=0,heartwood=0,aether=0,relics=0,relic=0,tidal=0,routes=0,glass=0,story=[0]*8,supplies=[0,0,0],weapon_choice=[1,1],armor=[3,2],advancement=[130,0,1,0])
            (seed/(cold.WORLD+"."+ids[name]+".fog")).write_bytes(live.EMPTY_MAP)
        (seed/cold.LEDGER).write_text(json.dumps(dict(version=14,profiles=heroes)))
        (seed/cold.WORLD).write_bytes(live.EMPTY_MAP)
        (seed/cold.BINDING).write_text("127.0.0.1:24781\n")
        cold.backup(seed,base/"snapshot")
        db=base/"checkpoint.db";live.seed(base/"snapshot",db)
        cert=base/"cert";cert.mkdir()
        subprocess.run(["openssl","req","-x509","-newkey","rsa:2048","-nodes","-days","1","-keyout",cert/"eldryth.key","-out",cert/"eldryth.crt","-subj","/CN=localhost","-addext","subjectAltName=DNS:localhost"],check=True,capture_output=True)
        clients=[isolated_env(base,f"session-soak-client-{i}") for i in range(count)]
        for name,(env,_,_) in zip(names,clients):
            env["XDG_CACHE_HOME"]=str(Path(env["XDG_DATA_HOME"])/"cache")
            folder=Path(env["XDG_DATA_HOME"])/"godot/app_userdata/Radical Origins"
            (folder/"test.pass").write_text(passes[name]);(folder/"eldryth_test_ca.crt").write_bytes((cert/"eldryth.crt").read_bytes())
        previous=None
        stats=[]
        for r,(phase,server_binary,client_pack,realm_build) in enumerate(phases):
            log=output/f"authority-{r}.log"
            with log.open("w") as stream:
                proc=subprocess.Popen([sys.executable,"-Bu",ROOT/"scripts/realm_live.py",db,"serve",server_binary,cert],stdout=stream,stderr=subprocess.STDOUT)
            jobs=[]
            try:
                wait(proc,log,"Eldryth TLS ready")
                pid=int(log.read_text().split("Authority PID ")[1].splitlines()[0])
                max_rss=0;cpu_start=None;cpu_end=None;active_start=time.monotonic()
                for i,(env,_,_) in enumerate(clients):
                    f=output/f"client-{r}-{i}.log"
                    with f.open("w") as stream:
                        chosen_pack=old_pack if recovery and phase in ("upgrade","forward") and i%2==0 else client_pack
                        p=subprocess.Popen(["godot","--headless","--main-pack",chosen_pack,"--script",ROOT/"tests/session_soak_qa.gd","--","--isolated-local-qa",names[i],str(r),str(seconds),str(count),str(realm_build)],env=env,stdout=stream,stderr=subprocess.STDOUT)
                    jobs.append((p,f))
                deadline=time.monotonic()+150+seconds
                while any(p.poll() is None for p,_ in jobs):
                    if proc.poll() is not None or time.monotonic()>deadline:raise AssertionError("Authority exited or client deadline")
                    for p,f in jobs:
                        if p.poll() not in (None,0) or "SCRIPT ERROR" in f.read_text():raise AssertionError(f"Client failed: {f}")
                    status=Path(f"/proc/{pid}/status").read_text()
                    rss=int(next(line for line in status.splitlines() if line.startswith("VmRSS:")).split()[1])
                    max_rss=max(max_rss,rss)
                    fields=Path(f"/proc/{pid}/stat").read_text().rsplit(")",1)[1].split()
                    ticks=int(fields[11])+int(fields[12])
                    if cpu_start is None:cpu_start=ticks
                    cpu_end=ticks
                    time.sleep(.25)
                for i,(p,f) in enumerate(jobs):
                    s=f.read_text()
                    if p.returncode or "SCRIPT ERROR" in s or f"PASS: exit {names[i]} round {r} reward {r+1}" not in s or s.count("PASS: active tick ")!=seconds//5:raise AssertionError(f"Unexpected client log {f}")
                stats.append(dict(round=r,phase=phase,build=realm_build,clients=count,elapsed_seconds=round(time.monotonic()-active_start,2),peak_authority_rss_kib=max_rss,authority_cpu_seconds=round((cpu_end-cpu_start)/os.sysconf("SC_CLK_TCK"),2)))
            finally:
                for p,_ in jobs:
                    if p.poll() is None:p.kill();p.wait(timeout=5)
                proc.terminate();proc.wait(timeout=10)
            if "SCRIPT ERROR" in log.read_text() or "checkpoint unavailable" in log.read_text():raise AssertionError("Authority log")
            with live.writer(db) as conn:files=live.read_state(conn)
            ledger=json.loads(files[cold.LEDGER])
            assert ledger["version"]==14 and set(ledger["profiles"])==set(ids.values())
            for i,(identity,hero) in enumerate(heroes.items()):
                stock=[0,r+1,0] if i%4<2 else [r+1,0,0]
                expected=dict(hero,supplies=stock)
                assert ledger["profiles"][identity]==expected,(r,identity,ledger["profiles"][identity],expected)
            for env,fixture,original in clients:assert digest(fixture)==original
            if previous:
                for path in [cold.WORLD]+[cold.WORLD+"."+identity+".fog" for identity in heroes]:
                    before,after=json.loads(previous[path]),json.loads(files[path])
                    for field in ("rows","broad"):assert all(a&b==a for a,b in zip(before[field],after[field]))
                    for field in ("towns","provinces"):assert before[field]&after[field]==before[field]
            previous=files
            print("PASS: round",r+1,count,"unchanged identities, exactly one new personal herb each, no fog rewind",stats[-1],flush=True)
        result=dict(scope="isolated-loopback-Linux-TLS",build=build,pack_sha256=pack_sha,native_sha256=native_sha,rounds=stats,successful_sessions=count*len(phases),wall_seconds=round(time.monotonic()-started,2))
        (output/"summary.json").write_text(json.dumps(result,indent=2)+"\n")
        print("PASS:",json.dumps(result),flush=True)

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("binary",type=Path);p.add_argument("pack",type=Path);p.add_argument("output",type=Path)
    p.add_argument("--build",type=int,default=3066);p.add_argument("--rounds",type=int,default=3);p.add_argument("--seconds",type=int,default=30);p.add_argument("--count",type=int,default=4)
    p.add_argument("--recovery-binary",type=Path);p.add_argument("--recovery-pack",type=Path);p.add_argument("--recovery-build",type=int)
    a=p.parse_args()
    if not 1<=a.count<=8 or not 1<=a.rounds<=5 or not 10<=a.seconds<=60 or a.seconds%5:p.error("Bounded rounds 1-5 and seconds 10-60 divisible by five")
    recover_args=(a.recovery_binary,a.recovery_pack,a.recovery_build)
    if any(recover_args) and not all(recover_args):p.error("Supply all three recovery pins")
    recovery=(a.recovery_binary.resolve(strict=True),a.recovery_pack.resolve(strict=True),a.recovery_build) if all(recover_args) else None
    run(a.binary.resolve(strict=True),a.pack.resolve(strict=True),a.output.resolve(),a.rounds,a.seconds,count=a.count,build=a.build,recovery=recovery)
