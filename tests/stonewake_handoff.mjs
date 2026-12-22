// Run with node tests/stonewake_handoff.mjs <local review export root>.
// File integrity only. Confirm current owner decisions independently.
import {readFileSync} from "node:fs";
import {join} from "node:path";
import {createHash} from "node:crypto";
import assert from "node:assert/strict";
const root=process.argv[2];
assert(root,"Pass the review export root");
const read=path=>readFileSync(join(root,path));
const manifest=name=>JSON.parse(read("public/previews/stonewake-r2/"+name+"-manifest.json"));
const v=manifest("verification"), i=manifest("integration");
assert.equal(i.review_key,"architecture-stonewake:in-game:2");
assert.equal(v.review_key,i.review_key);
assert.equal(v.approved_parent,"architecture-stonewake:model:1");
assert.deepEqual(i.parent_links,["architecture-stonewake:concept:1",v.approved_parent]);
const check=(file,pin)=>{
  const bytes=read("model-sources/stonewake-r2/"+file);
  assert.equal(createHash("sha256").update(bytes).digest("hex"),pin,file);
  return bytes.length;
};
const assets=v.approved_models_unchanged;
assert.equal(Object.keys(assets).length,4);
for(const [name,info] of Object.entries(assets)){
  assert.match(name,/^stonewake_(craft_hall_[ab]|trade_hall|spirit_well)\.glb$/);
  assert.equal(check("project/assets/"+name,info.sha256),info.bytes);
}
check("review-artifacts/StonewakeContextReviewR2.pck",i.artifacts.godot_pck_sha256);
check("review-artifacts/stonewake-context-r2.glb",i.artifacts.context_glb_sha256);
check("stonewake-context-r2.blend",i.artifacts.context_blend_sha256);
assert.equal(v.placements.length,11);
const locations=new Set();
for(const p of v.placements){
  assert(Object.hasOwn(assets,p.asset));
  assert([p.x,p.depth,p.yaw_radians,p.scale].every(Number.isFinite) && p.scale>0);
  locations.add(JSON.stringify([p.x,p.depth]));
}
assert.equal(locations.size,11);
console.log("PASS Stonewake R2 — four model digests, three context files and eleven distinct placement anchors");
