"""Build the individual papers and the Japanese guide, then assemble and test the volume."""
from pathlib import Path
import json
import sys
import re
import os
import zipfile
from hashlib import sha256
import typst
import pymupdf as pdf
import audit

base=Path(__file__).parent.resolve()
os.chdir(base)
papers=sorted(Path('papers').glob('*.typ'))
parts=json.loads(Path('records/parts.json').read_text())
guide_len=1+len(parts)
assert len(papers)==len(audit.catalog)==14
volume='Continual-Learning-Archive.pdf'
bundle='Continual-Learning-Archive.zip'
supply='Theory-and-checks.zip'

def typeset(source):
    try:
        data,warnings=typst.compile_with_warnings(str(source.resolve()),root=str(base))
    except Exception as e:
        print(getattr(e,'diagnostic',str(e))[:2000])
        raise
    if warnings:
        raise RuntimeError([str(w) for w in warnings])
    return pdf.open(stream=data,filetype='pdf'), data

def check_shape(doc):
    for p in doc:
        assert len(p.get_text().strip())>130, (p.number,'empty page')
        for b in p.get_text('blocks'):
            assert 0<=b[0] and b[2]<p.rect.width and b[3]<p.rect.height, (p.number,b[:4])
        for l in p.get_links():
            if l['kind']==pdf.LINK_URI:
                assert l['uri'].startswith('https://'),l
            else:
                assert l['kind']==pdf.LINK_GOTO and 0<=l['page']<len(doc)
        assert not re.search(r'(/home/|/media/|/tmp/|file://|TODO|TBD|\ufffd)',p.get_text())

def pdf_build():
    Path('pdf').mkdir(exist_ok=True)
    data=[]
    docs=[]
    first=guide_len+1
    for n,src in enumerate(papers,1):
        num=f'{n:02}'
        assert src.name.startswith(num+'-')
        doc,pdf_bytes=typeset(src)
        check_shape(doc)
        assert 'ABSTRACT' in doc[0].get_text()
        assert 'References and provenance' in ''.join(p.get_text() for p in doc)
        assert all(len(p.get_text().split())>=100 for p in doc),src
        title=doc.metadata['title']
        assert title
        data.append(dict(num=num,title=title,stem=src.stem,first=first,last=first+len(doc)-1))
        docs.append(doc)
        (Path('pdf')/(src.stem+'.pdf')).write_bytes(pdf_bytes)
        print(src.stem,len(doc),[len(p.get_text().split()) for p in doc])
        first+=len(doc)
    Path('records/contents.json').write_text(audit.dump(data))
    guide,_=typeset(Path('guide.typ'))
    print('Japanese guide',len(guide))
    if len(guide)!=guide_len:
        for p in guide:
            print(p.number,repr(p.get_text()[-128:]))
        raise ValueError('Reflow in front matter')
    book=pdf.open()
    book.insert_pdf(guide)
    toc=[[1,'継続学習の研究記録',1]]
    for i,group in enumerate(parts):
        toc.append([2,group['id']+'   '+group['name'],i+2])
    links=[]
    firstpage=book[0]
    for i,g in enumerate(parts):
        hits=[r for r in firstpage.search_for(g['name']) if r.x0<150]
        assert len(hits)==1,(g,hits)
        y=hits[0].y0
        links.append((0,pdf.Rect(52,y-3,558,y+34),i+1))
    for j,g in enumerate(parts):
        toc.append([1,g['id']+'   '+g['name'],data[g['lo']-1]['first']])
        index=guide[j+1]
        for n in range(g['lo']-1,g['hi']):
            p=data[n]
            y=[r.y0 for r in index.search_for(p['num']) if r.x0<70 and r.y0>100 and r.y0<675]
            assert len(y)==1,(n,y)
            links.append((j+1,pdf.Rect(51,y[0]-2,559,y[0]+85),p['first']-1))
            toc.append([2,p['num']+'   '+audit.catalog[n]['jp'],p['first']])
            for level,title,page in docs[n].get_toc():
                toc.append([level+2,title,p['first']+page-1])
            book.insert_pdf(docs[n])
            for k in range(p['first']-1,p['last']):
                links.append((k,pdf.Rect(65,731,249,762),j+1))
    for page,rect,dest in links:
        book[page].insert_link({'kind':pdf.LINK_GOTO,'from':rect,'page':dest,'to':pdf.Point(0,0)})
    book.set_toc(toc,collapse=2)
    book.set_metadata({'title':'継続学習の研究記録  |  Continual Learning Research Archive',
                       'author':'Continual Learning Research Archive','subject':'14 research papers, December 2026'})
    book.save(volume,deflate=True,garbage=4)
    with pdf.open(volume) as out:
        check_shape(out)
        assert len(out)==first-1
        assert len(out.get_toc())==len(toc)
        for j in range(guide_len):
            expected=([1,2,3,4] if j==0 else [p['first']-1 for p in data[parts[j-1]['lo']-1:parts[j-1]['hi']]])
            assert [l['page'] for l in out[j].get_links() if l['kind']==pdf.LINK_GOTO]==expected
        for n,p in enumerate(data):
            doc=docs[n]
            for i,page in enumerate(doc):
                q=out[p['first']-1+i]
                assert page.get_text()==q.get_text()
                assert [l['uri'] for l in q.get_links() if l['kind']==pdf.LINK_URI]==[l['uri'] for l in page.get_links()]
        print('Volume',len(out),'pages,',len(out.get_toc()),'bookmarks,',len(links),'internal links')
    return data

def theory(capture):
    wanted=[p for x in audit.catalog[:4] for p in x['paths'] if p.endswith(('.lean','.py','.toml','lean-toolchain','.json')) and 'captions.json' not in p]
    hashes={r[66:]:r[:64] for r in Path('records/sources.sha256').read_text().splitlines()}
    if capture:
        with zipfile.ZipFile(supply,'w',compression=zipfile.ZIP_DEFLATED) as z:
            for p in sorted(wanted):
                assert '..' not in Path(p).parts
                content=(base/'../../..'/p).read_bytes()
                z.writestr(p,content)
    with zipfile.ZipFile(supply) as z:
        assert z.testzip() is None
        assert set(wanted)==set(z.namelist())
        for p in wanted:
            assert sha256(z.read(p)).hexdigest()==hashes[p]

def pack(data):
    files=[Path(x) for x in (volume,supply,'README.md','guide.typ','style.typ','bibliography.json',
           'requirements.txt','audit.py','build.py','records/catalog.json','records/parts.json','records/contents.json',
           'records/checks.txt','records/sources.sha256','records/analysis.md','records/tables.json',
           'records/lean.log','records/discovery.log','records/verification.md','records/verify_theory.py')]
    files+=papers+[Path('pdf')/(p['stem']+'.pdf') for p in data]
    checks=Path('SHA256SUMS')
    checks.write_text(''.join(f'{sha256(f.read_bytes()).hexdigest()}  {f}\n' for f in files))
    with zipfile.ZipFile(bundle,'w',compression=zipfile.ZIP_DEFLATED) as z:
        for f in files+[checks]:
            z.write(f,arcname='Continual-Learning-Archive/'+str(f))
    with zipfile.ZipFile(bundle) as z:
        assert z.testzip() is None
        print(len(z.namelist()),'files in ZIP')
if __name__=='__main__':
    assert __debug__
    assert audit.check(json.loads(Path('records/tables.json').read_text()))==Path('records/checks.txt').read_text()
    theory('--collect-theory' in sys.argv)
    data=pdf_build()
    if '--pdf-only' not in sys.argv:
        pack(data)
