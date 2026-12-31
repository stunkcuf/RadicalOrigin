#!/usr/bin/env python3
"""Run from retained R95 root after actual fixtures; this summarizes, never generates fixture evidence."""
import json, pathlib, hashlib, collections
root=pathlib.Path("r95/qa")
cases=["first","connected","stock","remote","gap","rejection","stale","leave"]
data={n:json.loads((root/n/"route.json").read_text()) for n in cases}
summary={}
for name,x in data.items():
 rows=x["presentation_rows"]; craft=[a for a in rows if 150<=a["tick"]<=246 and name in ("connected","remote","first")]
 summary[name]={"fixture_failures":x["fails"],"presentation_failure":x["presentation_failure"],"route_ticks":x["route_ticks"],"travel_m":x["travel_m"],"durable":x["durable"],"authority_tx":x["tx"],"role_rows":x["role_rows"],"events":x["presentation_events"],"samples":len(rows),"local_body_mesh_counts":sorted({r["local_body_parts"] for r in rows}),"minimum_local_native_mesh_bound_gap_m":min((r["local_body_box_distance"] for r in rows),default=None),"minimum_context_box_gap_m":min((r["context_box_distance"] for r in rows),default=None),"max_sampled_bone_step_deg":max((r["max_bone_step_deg"] for r in rows),default=None),"craft_sampled_mesh_center_frustum_histogram":dict(sorted(collections.Counter(s["candidate_parts_frustum"] for s in craft).items())),"exact_rows_sha256":hashlib.sha256((root/name/"route.json").read_bytes()).hexdigest(),"log_sha256":hashlib.sha256((root/name/"run.log").read_bytes()).hexdigest()}
stock,connected=data["stock"],data["connected"]
keys=[k for k in stock if k not in ("presentation_rows","presentation_events","mount_on")]
print(json.dumps({"scope":"source-only native headless Godot 4.8, fixed-step local input and authority; no qualifying video, physical Windows/GPU or WAN; fixture-only code and exact HOLD asset","parent":"1bdfec6b1b71c75051d684b0daad66da72d3e1ad","pins":{str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in [root/"host/trial_runtime.gd",root/"host/renn_connected_role_probe.gd",root/"host/renn_role_receipt.gd",root/"renn_connected_role_probe_first.gd",root/"route_fixture.gd",root/"run.sh",pathlib.Path("recovery76/frozen/deliver/game.pck"),pathlib.Path("renn/deliver/Artificer-Renn-Articulation-R1-HOLD.glb"),pathlib.Path("r88/intake/extracted/assets/Renn-Open-Workspace-R1-Two-Roof-Slots.glb")]},"stock_vs_connected_exact":{k:stock[k]==connected[k] for k in keys},"cases":summary},indent=2))
