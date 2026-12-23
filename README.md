# Continual Learning Research ｜ 継続学習の研究記録

**経験を重ねると、次の課題をより少ない例で学べるようになるか。**

[合冊PDF・全178ページ](editions/2026-12-23/collection.pdf) · [Lean 4 証明と検証手順](editions/2026-12-23/lean/) · [一括ダウンロード](https://github.com/tamoharu/continual-learning-research/archive/refs/heads/main.zip)

The December 23, 2026 edition contains 14 English research manuscripts, a Japanese guide and Lean 4 sources. The papers are AI-assisted, unreviewed research manuscripts. Each proof covers specific mathematical statements. Empirical results require separate validation.

## 読み始める場所

- **経験と適応**　AとCは、過去の経験が少数例からの学習を助ける条件と、かえって妨げる条件を調べる。
- **記憶量と教示の費用**　Bは未来の質問のために必要な記憶量、Fは過去の知識が節約できる教示数を扱う。
- **文脈内学習と重みの更新**　Dは教示の量が逆引きに与える効果、Nはモデル自身の予測を教師にしたときの安定性を検証する。

## 2026年12月23日版

通し頁は合冊PDFのページ番号です。各稿の番号から個別PDFを開けます。

|論文 PDF|通し頁|主結果と限界|証明|
|---|---:|---|---|
|[A　経験と少数例学習](editions/2026-12-23/pdf/A.pdf)|1–12|ニュースでは経験が有効。発話試験では逆転し、データと学習器の影響は未分離。|[Lean A](editions/2026-12-23/lean/A/)|
|[B　未来の推論に必要な記憶量](editions/2026-12-23/pdf/B.pdf)|13–26|二期の疎グラフで条件付き Θ(n log n) ビット。中間容量での最適性は未解決。|[Lean B](editions/2026-12-23/lean/B/)|
|[C　初回予測と適応速度](editions/2026-12-23/pdf/C.pdf)|27–38|初回50%を保ち更新方向を交換すると後続正答率が71.41%から60.96%に低下。|[Lean C](editions/2026-12-23/lean/C/)|
|[D　部分教示と逆引き](editions/2026-12-23/pdf/D.pdf)|39–56|小型モデルで+15.15ポイント、凍結Qwenの出力アダプタで+4.29ポイント。|[Lean D](editions/2026-12-23/lean/D/)|
|[E　既習能力による教示](editions/2026-12-23/pdf/E.pdf)|57–66|学習時に利用できるが、今回の共起だけを使う対照を超えない。|[Lean E](editions/2026-12-23/lean/E/)|
|[F　旧知識と教示の節約](editions/2026-12-23/pdf/F.pdf)|67–82|結合制約下で19件から1件へ。実記事で誤訂正を防ぐ確認費用は残る。|[Lean F](editions/2026-12-23/lean/F/)|
|[G　未知語の一回学習](editions/2026-12-23/pdf/G.pdf)|83–93|語彙補正を揃えると前史による改善は−0.16ポイント。|[Lean G](editions/2026-12-23/lean/G/)|
|[H　共同学習との差と忘却](editions/2026-12-23/pdf/H.pdf)|94–105|ニュースの最終損失差0.1745に対し、直後からの悪化は0.0025 nat/トークン。|[Lean H](editions/2026-12-23/lean/H/)|
|[I　生成リプレイと複製](editions/2026-12-23/pdf/I.pdf)|106–116|合成条件で逐語一致除外を検証。Qwenでの複製の必要性は未確定。|[Lean I](editions/2026-12-23/lean/I/)|
|[J　統合器と履歴の利用](editions/2026-12-23/pdf/J.pdf)|117–127|履歴に反応しても、固定補正を実用幅以上に上回るとは限らない。|[Lean J](editions/2026-12-23/lean/J/)|
|[K　検証済み解と強化学習](editions/2026-12-23/pdf/K.pdf)|128–138|訓練検証回数を制限すると差は−0.14ポイント。完了ラウンドも異なる。|[Lean K](editions/2026-12-23/lean/K/)|
|[L　会話記憶の内在化](editions/2026-12-23/pdf/L.pdf)|139–148|5会話で追加学習は質問のみの成績を改善。根拠付きでは低下。|[Lean L](editions/2026-12-23/lean/L/)|
|[M　保存と検索の競合](editions/2026-12-23/pdf/M.pdf)|149–159|1人分の字幕で全保持により対象窓の検索は純増4問、正答は純減9問。|[Lean M](editions/2026-12-23/lean/M/)|
|[N　ICL自己蒸留と教師の劣化](editions/2026-12-23/pdf/N.pdf)|160–178|小型モデルで自己一致96.12%でも正答率11.72%。初期予測の保護で回復したが調整済み通常学習への優位は未確立。|[Lean N](editions/2026-12-23/lean/N/)|

## 公開範囲と旧版

研究記録をもとにAIが執筆・検証を支援した未査読の原稿です。論文間で実験やデータを共有する場合があります。各稿の証明対象と実験条件は本文を参照してください。新版には論文PDFと形式証明を収録し、対話や字幕の原文、モデル重み、学習環境一式は含めていません。

[2026年12月18日版の研究総括](editions/2026-12/README.md) · [旧版PDF・52ページ](editions/2026-12/Continual-Learning-Archive.pdf) · [旧版の理論資料](theory/)

旧版の番号01〜14と新版の記号A〜Nは別の構成です。旧版の資料は従来のパスに保存しています。
