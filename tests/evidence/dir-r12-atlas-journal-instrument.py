"""QA-only source instrumentation. Trace actual painted map and journal text."""
from pathlib import Path
import json
root=Path(__file__).parent
hud=root/'host-journey/qa_trial_hud.gd'
ver=root/'host-journey/verify.gd'
sw=root/'source-wip/trial_hud.gd'
# Existing R10 instrumented QA HUD already matches retained cumulative baseline.
# Only add the new draw traces to exact same source. For an after run, patch the
# underlying HUD and the QA copy with the same unique replacements.
replacements=[
('var qa_objective_next:String=""\n','var qa_objective_next:String=""\nvar qa_navigation_draws:Array=[]\n'),
('func text(at:Vector2,s:String,px:=14,c:=Color.WHITE):\n\tdraw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)',
 'func text(at:Vector2,s:String,px:=14,c:=Color.WHITE):\n\tif is_instance_valid(trial) and (trial.map_open or trial.journal_open):\n\t\tqa_navigation_draws.append({"kind":"text","view":"map" if trial.map_open else "journal","text":s,"at":[at.x,at.y],"px":px,"w":font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x,"height":font.get_height(px),"rect":[size.x,size.y]})\n\tdraw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,c)'),
('qa_recovery_draws.clear();qa_prompt_draws.clear();qa_objective_next=""\n','qa_navigation_draws.clear();qa_recovery_draws.clear();qa_prompt_draws.clear();qa_objective_next=""\n'),
('\tdraw_string(font,at,line,HORIZONTAL_ALIGNMENT_LEFT,width,actual,color)\n',
 '\tif is_instance_valid(trial) and trial.journal_open and trial.adventure_log_page:\n\t\tqa_navigation_draws.append({"kind":"log","view":"journal","text":line,"source":value,"at":[at.x,at.y],"px":actual,"w":font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x,"height":font.get_height(actual),"max":width,"rect":[size.x,size.y]})\n\tdraw_string(font,at,line,HORIZONTAL_ALIGNMENT_LEFT,width,actual,color)\n'),
]
s=hud.read_text()
if 'var qa_navigation_draws' not in s:
    for old,new in replacements:
        assert s.count(old)==1,(old[:80],s.count(old))
        s=s.replace(old,new)
    hud.write_text(s)
v=ver.read_text()
if 'qa_navigation_draws' not in v:
    i=v.index('\n\t\tif FileAccess.get_file_as_string("res://qa_"+name+".gd")')
    add=''.join('\n\t\t\texpected=expected.replace('+json.dumps(old,ensure_ascii=False)+','+json.dumps(new,ensure_ascii=False)+')' for old,new in replacements)
    ver.write_text(v[:i]+add+v[i:])
