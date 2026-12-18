#let refs = json("bibliography.json")
#let ink=rgb("16293d")
#let blue=rgb("165a83")
#let teal=rgb("00675f")
#let pale=rgb("edf4f6")
#let rust=rgb("a24c2e")
#let sans="Noto Sans"
#let little(it)=text(font:sans,size:8.5pt,fill:blue,weight:"bold",tracking:0.45pt,it)
#let cite(k)={
  let (who,yr,t,u)=refs.at(k)
  link(u,text(fill:blue,who+if yr!=""{" ("+yr+")"}else{""}))
}
#let doc(num,topic,title,body)={
 set document(title:title,author:"Continual Learning Research Archive")
 set page(paper:"us-letter",margin:(x:1.05in,top:0.95in,bottom:0.92in),
 header:context {if counter(page).get().first()>1 {little[CONTINUAL LEARNING #h(0.45em) / #h(0.45em) #num #h(1fr) #upper(topic)]}},
 footer:context {line(length:100%,stroke:0.45pt+rgb("a8bac3"));v(4pt);text(font:sans,fill:ink,size:8pt)[Research archive    /    December 2026 #h(1fr) #num #h(0.5em) · #h(0.5em) #counter(page).display("1 / 1",both:true)]})
 set text(font:"Libertinus Serif",size:if num in ("03","06","08","11","13","14"){10.65pt}else{11pt},lang:"en",fill:rgb("14212c"),ligatures:true)
 set par(justify:true,leading:if num in ("03","06","08","11","13","14"){0.51em}else{0.55em},spacing:0.73em)
 set heading(numbering:"1.1")
 show heading: it=>block(above:1.18em,below:0.62em,sticky:true)[#set text(font:sans,weight:"bold",size:if it.level==1{13pt}else{10.5pt},fill:ink)
 #if it.numbering!=none {text(fill:teal,counter(heading).display(it.numbering));h(0.6em)}
 #it.body]
 show raw: set text(font:"DejaVu Sans Mono",size:8.4pt)
 show math.equation.where(block:true):set block(above:0.68em,below:0.68em)
 show figure: set block(above:1.1em,below:1.1em)
 show figure.caption: it=>block(width:100%)[#set text(size:9.7pt)
  #set par(leading:0.43em,justify:false)
  #text(weight:"bold",fill:ink)[#it.supplement #it.counter.display(it.numbering).] #it.body]
 little[CONTINUAL LEARNING    /    RESEARCH ARCHIVE #h(1fr) #num   ·   #upper(topic)]
 v(4pt)
 line(length:100%,stroke:1.45pt+ink)
 v(9pt)
 block(width:100%)[#set par(justify:false,leading:6pt)
 #let cut=(3,7,4,0,5,0,5,6,5,7,4,7,7,6).at(int(num) - 1)
 #let words=title.split(" ")
 #set text(size:21pt,font:sans,weight:"bold",fill:ink)
 #if cut>0 {words.slice(0,cut).join(" ");linebreak();words.slice(cut).join(" ")}else{title}]
 v(4pt)
 body
}
#let absbox(it)=block(inset:(x:1.6em,y:.7em),width:100%,above:3pt,below:8pt)[
 #set text(size:10.4pt)
 #set par(leading:0.5em)
 #align(center,little[ABSTRACT])
 #it]
#let tab(head,rows,caption,cols:auto)={
 let n=head.len()
 figure(kind:table,supplement:[Table],caption:caption,{
 set text(font:sans,size:8.65pt)
 set par(justify:false)
 table(columns:if cols==auto{(1fr,)+ (auto,)*(n - 1)}else{cols}, align:(x,y)=>if x==0 {left}else{right},
 inset:(x:5pt,y:4.4pt),stroke:none,
 fill:(x,y)=> if y==0 {ink} else if calc.even(y){pale},
 ..head.map(t=>text(fill:white,weight:"bold",t)),..rows.flatten(),
 table.hline(stroke:.5pt+ink))})
}
#let bars(data,cap,max:100,wide:33%,val:15%)={
 figure(kind:image,supplement:[Figure],caption:cap,block(width:100%,inset:(x:6pt,y:5pt))[
 #set text(font:sans,size:8.7pt)
 #set par(justify:false)
 #grid(columns:(wide,1fr,val),gutter:5pt,align:(left+horizon,left+horizon,right+horizon),
 ..data.map(r=>(
 r.at(0),block(height:8pt,width:100%,fill:rgb("edf1f3"))[#block(height:100%,width:r.at(1)/max*100%,fill:r.at(3,default:teal))],r.at(2)
 )).flatten())])
}
#let rule(name,body)=block(width:100%,fill:pale,inset:8pt,stroke:(left:1.8pt+teal),breakable:false)[#text(weight:"bold",fill:teal,name)#h(0.35em)#body]
#let end(keys,note)={
  heading(numbering:none,level:1)[References and provenance]
  set text(size:9.4pt)
  set par(leading:0.4em,spacing:0.55em,justify:false)
  for k in keys.split(" "){
   let (who,yr,t,u)=refs.at(k)
   block(breakable:false,above:4pt,below:4pt)[#strong(who)#if yr!=""{[ (#yr)]}. #link(u,text(fill:blue,t))#if not t.ends-with("?"){[.]} #if u.contains("arxiv.org"){[arXiv #u.split("/abs/").last().]}]
  }
  v(3pt)
  [*Research record.* #note]
}
