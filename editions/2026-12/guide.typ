#import "style.typ": ink,teal,rust,blue,pale,sans,little
#let parts=json("records/parts.json")
#let info=json("records/catalog.json")
#let loc=json("records/contents.json")
#let ja="Noto Sans CJK JP"
#let total=loc.last().last
#set document(title:"継続学習の研究記録",author:"Continual Learning Research Archive")
#set page(paper:"us-letter",margin:(x:55pt,top:54pt,bottom:55pt),
 header:context [#little[CONTINUAL LEARNING #h(0.45em) / #h(0.45em) RESEARCH ARCHIVE #h(1fr) DECEMBER 2026]],
 footer:context [#line(length:100%,stroke:0.5pt+rgb("a4bdc5"))
 #v(2pt)
 #text(font:ja,size:8pt,fill:blue)[継続学習の研究記録　　日本語ガイド #h(1fr) #counter(page).display()　/　#total]])
#set text(lang:"ja",font:ja,fill:ink,size:10pt)
#set par(leading:.66em,spacing:0.7em,justify:false)
#let bar=block(height:3pt,width:100%,fill:ink)
#let label(body)=text(font:ja,weight:"bold",size:10.5pt,fill:teal,body)
#let strip(s,t) = block(width:100%,inset:(x:11pt,y:8pt),fill:pale,stroke:(left:2pt+teal))[
  #label(s)
  #v(1pt)
  #set text(size:10pt)
  #t
]
#bar
#v(15pt)
#text(font:ja,size:31pt,weight:"bold")[継続学習の研究記録]
#v(6pt)
#text(size:15pt,fill:teal,weight:"bold")[過去の経験は、いつ次の学習に役立つか]
#v(8pt)
#little[14 PAPERS #h(1em) / #h(1em) 04 PARTS #h(1em) / #h(1em) #total PAGES]
#v(16pt)
#block(width:97%)[
#set text(size:11.3pt)
昨日と同じ答えを返す二つのモデルが、今日の一例から同じことを学ぶとは限らない。何を覚えていたのかは、新しい情報を与えたときに初めて見えることがある。

この論文集では、過去の原文を読み返せない一つの学習器が、以前に得た能力を使って次の能力を獲得できるかを追う。原文の再利用や未来の文書の先取りを許した実験も、制約を緩めると何が変わるかを知るために収録した。
]
#v(12pt)
#for (i,g) in parts.enumerate() {
 let base=loc.at(g.lo - 1)
 let tail=loc.at(g.hi - 1)
 block(width:100%,above:4pt,below:7pt)[
 #line(length:100%,stroke:.5pt+rgb("a4bdc5"))
 #v(2pt)
 #grid(columns:(49pt,1fr,80pt),align:(left+horizon,left+horizon,right+horizon),
 text(font:sans,weight:"bold",size:18pt,fill:teal,g.id),
 [#text(size:12pt,weight:"bold",g.name)#v(1pt)#text(size:9.2pt,g.short)],
 little[pp. #base.first–#tail.last])
 ]
}
#v(9pt)
#strip[一つの結果を追う読み方][
第3論文で追加教示が減る条件を確かめ、第4論文で共有の仮定が崩れる場合を読む。第5論文では、同じ問いを実発話で試す。保持の測り方に関心があれば、第1・7・13論文を続けて読むと、平均値では見落とす三つの現象を比較できる。]
#v(14pt)
#label[どこまで到達したか]

#block(width:97%)[共有する規則が分かると次の教示を減らせた。実発話でも、いま学んだ役割が次の教師として働いた。一方、技能が増えるたびに学習が楽になることや、過去の原文なしで古い分野と最新分野の両方を守れることは、まだ確かめられていない。]
#v(1fr)
#text(size:8.8pt,fill:blue)[2026年12月18日版　　研究記録に基づく英語論文14本と日本語の読書案内。未査読の研究記録。]
#for (j,g) in parts.enumerate(){
 pagebreak()
 bar
 v(7pt)
 little[PART #g.id #h(1fr) #g.en]
 v(3pt)
 text(size:21pt,weight:"bold")[#g.name]
 v(4pt)
 block(width:99%)[#text(size:10.6pt,g.intro)]
 v(13pt)
 for i in range(g.lo - 1,g.hi){
  let d=info.at(i)
  let p=loc.at(i)
  block(width:100%,above:2pt,below:if g.hi - g.lo==2 {28pt}else{13pt})[
  #line(length:100%,stroke:.55pt+rgb("bcced3"))
  #v(6pt)
  #grid(columns:(38pt,1fr),align:(left+top,left+top),
  text(font:sans,weight:"bold",size:16pt,fill:teal,p.num),[
   #text(size:11.45pt,weight:"bold",d.jp) #h(1fr) #little[pp. #p.first–#p.last]
   #v(2pt)
   #text(font:sans,size:9.25pt,fill:blue,p.title)
   #v(5pt)
   #set text(size:10.1pt)
   #set par(leading:5.8pt,spacing:8pt)
   #d.result

   #text(weight:"bold",fill:teal)[判断]　#d.decision
  ])
  ]
 }
 v(1fr)
 strip(g.tag,g.note)
 v(4pt)
 text(size:8pt,fill:blue)[各項目を押すと本文へ移動します。ページ範囲は合冊版の通し番号、本文下部は各論文内の番号です。]
}
