// The invite test keeps one small atomic record. No automatic reset on error.
export const ledger = "radical_realm_127_0_0_1_24781.json";
export const world = ledger + ".world";
const empty = JSON.stringify({version:1,rows:Array(20).fill(0),broad:Array(20).fill(0),provinces:0,towns:0});
const fog = id => world+"."+id+".fog";
const check = valid => { if (!valid) throw Error("Invalid realm checkpoint"); };

function validate(state) {
  const {files,policy} = state;
  check(Array.isArray(policy) && policy.length > 0 && policy.length <= 8 &&
    new Set(policy).size === policy.length && policy.every(x => typeof x==="string" && /^[a-f0-9]{64}$/.test(x)));
  const {version,profiles} = JSON.parse(files[ledger]);
  check([10,11,12,13,14,15,16,17].includes(version) && profiles && typeof profiles==="object" && !Array.isArray(profiles));
  const ids = Object.keys(profiles);
  for (const hero of Object.values(profiles)) {
    check(hero && typeof hero==="object" && (!Object.hasOwn(hero,"awakening") ||
      (version>=15 && Number.isInteger(hero.awakening) && hero.awakening>=0 && hero.awakening<=2)));
    if (Object.hasOwn(hero,"witness_trail")) {
      const stage = hero.witness_trail;
      check(version>=16 && Number.isInteger(stage) && stage>=1 && stage<=8 &&
        Array.isArray(hero.story) && hero.story.length===8);
      for (let region=0;region<3;region++) {
        if (stage>2+region*2)
          check(Number.isInteger(hero.story[region]) && (hero.story[region]&1051)===1051);
      }
    }
    if (Object.hasOwn(hero,"accord")) {
      const a=hero.accord;
      check(version>=17 && Array.isArray(a) && a.length===4 && a.every(Number.isInteger) &&
        a[0]>=1 && a[0]<=5 && a.slice(1).every(n=>n>=0 && n<=999999) && hero.witness_trail===8);
      const counters=[hero.heartwood,hero.tidal,hero.clears];
      for (let i=0;i<3;i++) if (a[0]>=i+2) check(Number.isInteger(counters[i]) && counters[i]>a[i+1]);
    }
  }
  if (version>=11) for (const hero of Object.values(profiles))
    check(Array.isArray(hero.supplies) && hero.supplies.length===3 &&
      hero.supplies.every((n,i)=>Number.isInteger(n) && n>=0 && n<=[99,99,20][i]));
  if (version>=12) for (const hero of Object.values(profiles)) {
    const a = hero.advancement;
    check(Array.isArray(a) && a.length===4 && a.every((n,i)=>Number.isInteger(n)&&n>=0&&n<=(i===0?19000:7)));
    let level=1;
    while (level<20 && a[0]>=50*level*(level+1)) level++;
    check(a.slice(1).reduce((sum,n)=>sum+n,0)<=level-1);
  }
  if (version>=13) for (const hero of Object.values(profiles)) {
    const a=hero.armor;
    check(Array.isArray(a) && a.length===2 && a.every((n,i)=>Number.isInteger(n)&&n>=0&&n<=[3,2][i]) && (a[1]===0 || (a[0]&(1<<(a[1]-1)))!==0));
  }
  if (version>=14) for (const hero of Object.values(profiles)) {
    const a=hero.weapon_choice;
    check(Array.isArray(a) && a.length===2 && a.every((n,i)=>Number.isInteger(n)&&n>=0&&n<=[3,2][i]) && (a[1]===0 || (a[0]&(1<<(a[1]-1)))!==0));
  }
  check(ids.every(id=>policy.includes(id)) && Object.keys(files).length===ids.length+2);
  for (const name of [world,...ids.map(fog)]) {
    const map = JSON.parse(files[name]);
    check(Array.isArray(map.rows) && Array.isArray(map.broad));
  }
  check(new TextEncoder().encode(JSON.stringify(state)).length < 96000);
  return profiles;
}

export function seed(policy) {
  const state = {policy,files:{[ledger]:JSON.stringify({version:10,profiles:{}}),[world]:empty}};
  validate(state);
  return state;
}

export function boot(previous, generation) {
  validate(previous);
  return {...previous,generation,seq:0};
}

export function advance(previous,generation,{seq,file,data}) {
  const old = validate(previous);
  check(generation === previous.generation && seq === previous.seq+1);
  if (seq===1) {
    check(file==="" && data==="");
    return {...previous,seq};
  }
  check(typeof file==="string" && Object.hasOwn(previous.files,file) && typeof data==="string");
  const files = {...previous.files,[file]:data};
  if (file===ledger) {
    const {version,profiles} = JSON.parse(data);
    check(version>=JSON.parse(previous.files[ledger]).version);
    const removed=Object.keys(old).filter(id=>!Object.hasOwn(profiles,id));
    // One explicit, authenticated character deletion may commit at a time.
    // This makes a bulk ledger wipe invalid while keeping the profile and its
    // private fog record in the same durable transition.
    check(removed.length<=1);
    for (const [id,hero] of Object.entries(old))
      if(Object.hasOwn(profiles,id)) {
        check(["name","people","style"].every(k=>hero[k]===profiles[id]?.[k]));
        if (Object.hasOwn(hero,"awakening")) {
          check(Object.hasOwn(profiles[id],"awakening") &&
            (hero.awakening!==1 || profiles[id].awakening===1) &&
            (hero.awakening!==2 || [1,2].includes(profiles[id].awakening)));
        }
        // Witness reports are permanent and advance exactly one stage.
        const oldStage=hero.witness_trail??0, newStage=profiles[id].witness_trail??0;
        check(Number.isInteger(newStage) && newStage>=oldStage && newStage<=oldStage+1);
        const oldAccord=hero.accord?.[0]??0, newAccord=profiles[id].accord?.[0]??0;
        check(Number.isInteger(newAccord) && newAccord>=oldAccord && newAccord<=oldAccord+1);
		if (Array.isArray(hero.accord)) check(Array.isArray(profiles[id].accord) && hero.accord.slice(1).every((n,i)=>profiles[id].accord[i+1]===n));
        if (Array.isArray(hero.weapon_choice)) {
          const a=profiles[id].weapon_choice;
          check(Array.isArray(a) && a.length===2 && (a[0]&hero.weapon_choice[0])===hero.weapon_choice[0]);
        }
        if (Array.isArray(hero.armor)) {
          const a=profiles[id].armor;
          check(Array.isArray(a) && a.length===2 && (a[0]&hero.armor[0])===hero.armor[0]);
        }
        if (Array.isArray(hero.advancement)) {
          // XP cannot rewind; spent mastery is deliberately reassignable within the level budget.
          const a=profiles[id].advancement;
          check(Array.isArray(a) && a.length===4 && a[0]>=hero.advancement[0]);
        }
      }
    for (const id of Object.keys(profiles))
      if (!Object.hasOwn(old,id)) files[fog(id)]=empty;
    for (const id of removed) delete files[fog(id)];
  }
  const next = {...previous,seq,files};
  validate(next);
  return next;
}

