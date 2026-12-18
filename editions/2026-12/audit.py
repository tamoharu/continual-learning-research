"""Recalculate selected reported quantities from the archive, without model access."""
import csv
import hashlib
import json
import math
import sys
from collections import Counter
from pathlib import Path
from statistics import mean

here = Path(__file__).resolve().parent
records = here / 'records'
catalog = json.loads((records / 'catalog.json').read_text())
def dump(data):
    return json.dumps(data, ensure_ascii=False, allow_nan=False, indent=2) + '\n'

def take(root):
    """Read only specified study records. Exclude model text, paths and per-person fields."""
    def load(p):
        return json.loads((root/p).read_bytes())
    def table(p):
        with (root/p).open(encoding='utf8') as f:
            return list(csv.DictReader(f))
    files = sorted({p for d in catalog for p in d['paths']})
    indexes = {p:hashlib.sha256((root/p).read_bytes()).hexdigest() for p in files}
    data = {}
    data['04'] = load('research_notes/finite_cl/discovery/active.json')
    x = load('growth/results/relaychain.json')
    data['05'] = {k:{a:x['outputs'][k]['rates'][x['rows'].index([8,a])]
                    for a in ['link','off']} for k in ['probe','full']}
    m = load('recompression/meta/results/m1_frozen.json')['scores']['twins']
    data['06'] = {'preferred_both':m['full']['preferred_both'],
                  'full_error':m['full']['matched']['mean'],'pool_error':m['pool']['matched']['mean']}
    v = load('recompression/theta_readout/confirm.json')
    data['07'] = {a:{k:v['52_1_'+a+'_16_16_0'][k] for k in ['old','C','unknown']}
                  for a in ['noW','main']}
    base = '../jointeq/meta_cl/runs/je-j1-01/report_'
    data['08'] = {split:{k:{s:row[s] for s in ['final','n_seq','acq']} for k,row in
                           load(base+split+'.json').items()} for split in ('test','val')}
    doc = (root/'../meta_cl/docs/phase4b_consolidation.md').read_text()
    data['09']={}
    for start in ('**RegMean × 1.3（最良の単純手法','f v1（参考）','**f v2（ゲイン頭）','**blind 対照**'):
        row = next(t for t in doc.splitlines() if t.startswith('| '+start))
        data['09'][row.split('|')[1].strip().replace('**','')] = [
            float(v.split('／')[0].strip().replace('**','')) for v in row.split('|')[2:5]]
    d=load('../continual_hw/runs/p3_dlr_20261206/summary_lr_ceiling.json')['rule_a_A1_minus_A0_lr4x']['summary']
    data['10']={key:{k:d[key][k] for k in ('per_seed','seed_avg_ci')} for key in
                ('unseen_B1_pass@1','DB-hard-H_pass@1')}
    # Store aggregate contingency counts only. No source IDs or grades linked to questions.
    items=table('results/sdft_oracle/semantic/item_scores.csv')
    selected='SFT_QA_refine'
    data['11']={}
    for kind in ['E1','E2']:
        scores={}
        for r in items:
            if r['included']=='True' and r['kind']==kind:
                cells=scores.setdefault(r['condition'],{})
                assert r['key'] not in cells
                cells[r['key']]=r['correct']
        data['11'][kind]={}
        for name,cells in scores.items():
            assert scores[selected].keys()==cells.keys()
            counts=Counter(scores[selected][q]+cells[q] for q in cells)
            data['11'][kind][name]={v:counts[v] for v in ['11','10','01','00']}
    for key,source in [('12',''),('12b','scale/'),('13','flex/'),('14','baseline/')]:
        data[key]=table('pretrain/'+source+'scores.csv')
    data['13-timeline']=load('pretrain/flex/transformer_32768.json')['methods']['seq']['timeline']
    return {'sources.sha256':''.join(f'{h}  {p}\n' for p,h in indexes.items()),'tables.json':dump(data)}

def check(d):
    log=[]
    def add(tag,details):
        log.append(tag+'  '+details)
    def close(x,y,places):
        assert abs(x-y) <= 0.50001*10**(-places), (x,y,places)
    codes = [Counter(),Counter()]
    for word in range(128):
        syndrome=0
        for i in range(7):
            if (word >> i)&1:
                syndrome^=i+1
        codes[0][int(syndrome!=0)]+=8
        codes[1][(word>>4).bit_count()]+=8
    assert codes==[{0:128,1:896},{0:128,1:384,2:384,3:128}]
    add('01','1,024 histories, Hamming and overwrite error histograms '+str([dict(v) for v in codes]))
    bits=math.ceil(math.log2(2*7*8**16))
    assert bits==52
    add('03',f'ceil(log2(2 × 7 × 8^16)) = {bits} bits, given clock and sharing')
    a=d['04']['audit']
    reduction=100*(1-a['all_lessons']/d['04']['local']['all_lessons'])
    close(reduction,6.07,2)
    assert (a['alarms'],a['any_bad_composition'],a['post_instances'])==(64,18,4096)
    add('04',f'{reduction:.4f}% fewer lessons, 64 alarms, errors on 18 of 4,096')
    for k,v in d['05'].items():
        gap=v['link']-v['off']
        close(gap,{'probe':31.96,'full':5.97}[k],2)
        add('05',f'{k} difference {gap:+.4f} pp')
    close(100*d['06']['preferred_both'],99.62,2)
    add('06','Paired preference 99.62%')
    for h,z in zip(('noW','main'),((47.66,37.5,16.84),(49.22,14.84,3.91))):
        for v,t in zip(d['07'][h].values(),z):
            close(v,t,2)
        add('07',h+'  old, new and unseen '+str(z))
    j=d['08']['test']
    b,x,y=[j[k+'|64']['final'] for k in ('seq_lora@lr3e-4_s100','P_gen+lmx0.3@t1.0_ns128','replay_kl@10_lr3e-4_s200')]
    ratio=(x-b)/(y-b)
    ratio256=(j['P_gen+lmx0.3@t1.0_ns128|256']['final']-.128)/(.902-.128)
    close(ratio,.860,3)
    close(ratio256,.980,3)
    val=d['08']['val']
    for k,t in zip(('P_name_gen+lmx0.3@t1.0','D_name_gen+lmx0.3_novel','D_x_fresh+lmx0.3'),(.627,.636,.723)):
        assert val[k+'|64']['n_seq']==2
        close(val[k+'|64']['final'],t,3)
    add('08',f'N64 {ratio:.5f}, N256 {ratio256:.5f} using rounded separate references, duplicate panel checked')
    scale,learned,full,blind=d['09'].values()
    assert all(a>b for a,b in zip(scale,learned)) and max(abs(a-b) for a,b in zip(full,blind))<.0041
    add('09','Scale 1.3 exceeds v1, v2 and blind differ by at most 0.004 in displayed scores')
    for (k,v),goal in zip(d['10'].items(),(8.1,5.8)):
        score=v['seed_avg_ci']
        close(score['mean'],goal,1)
        assert score['lo']>0 and len(v['per_seed'])==3
        add('10',f'{k} difference and interval {score}')
    pairs=d['11']
    for k,v in pairs['E1'].items():
        z=pairs['E2'][k]
        assert sum(v.values())==45 and sum(z.values())==11
        t=[v[i]+z[i] for i in ('11','10','01','00')]
        assert sum(t[:2])==21
        assert t=={'C0':[5,16,4,31],'C1':[21,0,27,8],'FKL_warm':[17,4,4,31],
                   'SFT_QA_refine':[21,0,0,35],'SFT_coverage_lr1e4':[20,1,2,33],
                   'SFT_coverage_lr5e5':[11,10,5,30]}[k]
        add('11',f'Selected SFT vs {k}, both / SFT only / other only / neither {t}')
    for arch,goals in zip(('dense','ssm','moe'),[(.3987,.3149),(.3683,.2875),(.4118,.3321)]):
        r={(x['order'],x['recipe']):float(x['mean_NLL']) for x in d['12'] if x['arch']==arch}
        gaps=[r[o,'seq']-r[o,'mixed'] for o in ('012','210')]
        for gap,goal in zip(gaps,goals):
            close(gap,goal,4)
        add('12',f"{arch} forward/reverse gaps {gaps[0]:.6f}, {gaps[1]:.6f}. Mixed schedule shift {r['012','wsd']-r['012','mixed']:.6f}")
    r={x['method']:x for x in d['13'] if x['tokens_per_domain']=='32768' and x['arch']=='transformer'}
    gain=1-float(r['cycles']['vs_mixed'])/float(r['seq']['vs_mixed'])
    timeline=d['13-timeline']
    change=timeline[-1][0]-timeline[0][0]
    close(change,.0025,4)
    close(gain*100,74.3,1)
    close(float(r['cycles']['wiki_vs_seq']),.0043,4)
    add('13',f'{100*gain:.3f}% of gap closed, news deterioration {change:.6f}')
    for recipe,goal in zip(('seq','lwf','half','repeat','replay'),(6.103,5.662,5.998,6.125,5.347)):
        rows=[x for x in d['14'] if x['group'] in ('main','second') and x['method']=='new.'+recipe]
        assert {x['seed'] for x in rows}=={'42','43'} and len(rows)==2
        loss=mean(float(x['mean']) for x in rows)
        law=mean(float(x['law_vs_seq']) for x in rows)
        passes=sum(float(x['vs_seq'])<=-.02 and float(x['law_vs_seq'])<=.05 for x in rows)
        close(loss,goal,3)
        assert passes==(2 if recipe=='replay' else 0)
        add('14',f'{recipe} average {loss:.5f}, law change {law:+.5f}, criteria {passes}/2')
    return '\n'.join(log)+'\n'

if __name__=='__main__':
    if not __debug__:
        raise RuntimeError('Run without -O to enable numerical checks')
    if sys.argv[1:] in (['--capture'],['--source']):
        docs=take(here / '../../..')
        if '--capture' in sys.argv:
            for name,s in docs.items():
                (records/name).write_text(s)
        else:
            for name,s in docs.items():
                assert (records/name).read_text()==s, f'Originals differ from archive in {name}'
    elif sys.argv[1:]:
        raise SystemExit('Use no options for offline verification, or --source to compare original data.')
    out=check(json.loads((records/'tables.json').read_text()))
    if '--capture' in sys.argv:
        (records/'checks.txt').write_text(out)
    assert (records/'checks.txt').read_text()==out
    print(out,end='')
