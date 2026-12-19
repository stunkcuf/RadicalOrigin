// Verify that the local, secret-free staging action fails closed.
import assert from "node:assert/strict";
import {readFileSync,writeFileSync,mkdtempSync,existsSync,rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {join,resolve} from "node:path";
import {spawnSync} from "node:child_process";
const files=process.argv.slice(2).map(p=>resolve(p));
assert.equal(files.length,3,"Provide candidate Windows pack, candidate native tail, recovery native tail");
const root=mkdtempSync(join(tmpdir(),"progression-stage-qa-"));
const script=new URL("../scripts/prepare_progression_host.mjs",import.meta.url);
const run=(args,destination)=>spawnSync(process.execPath,[decodeURIComponent(script.pathname),...args,destination],{encoding:"utf8"});
try {
  const good=join(root,"valid");
  assert.equal(run(files,good).status,0);
  const receipt=readFileSync(join(good,"receipt.json"));
  const parsed=JSON.parse(receipt);
  assert.equal(parsed.scope,"local artifact assembly only, not deployed");
  assert.equal(parsed.variants.candidate.modules["state.mjs"],parsed.variants.recovery.modules["state.mjs"]);
  assert.equal(parsed.variants.candidate.parts.length,11);
  assert.equal(parsed.variants.recovery.parts.length,9);
  assert.notEqual(run(files,good).status,0);
  assert.deepEqual(readFileSync(join(good,"receipt.json")),receipt);
  for(let i=0;i<files.length;i++) {
    const damaged=readFileSync(files[i]);
    damaged[Math.floor(damaged.length/2)]^=1;
    const path=join(root,"corrupt-"+i),dest=join(root,"bad-"+i);
    writeFileSync(path,damaged);
    const args=[...files];args[i]=path;
    assert.notEqual(run(args,dest).status,0);
    assert(!existsSync(dest));
  }
  console.log("PASS: valid stage, three separately corrupted inputs refused before any output, existing stage preserved");
} finally {rmSync(root,{recursive:true,force:true});}
