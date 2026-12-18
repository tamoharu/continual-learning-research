# Continual Learning Research ｜ 継続学習の研究記録

**以前の経験を使って、次の能力をもっと少ない教示で獲得できるか。**

[合冊PDF・52ページ](editions/2026-12/Continual-Learning-Archive.pdf) · [日本語の研究総括](editions/2026-12/README.md) · [検算と証明の範囲](editions/2026-12/records/verification.md) · [一括ダウンロード](https://github.com/tamoharu/continual-learning-research/archive/refs/heads/main.zip)

This archive contains 14 short research papers in English, a Japanese reading guide, selected aggregate results, Lean 4 proofs and small reproducible experiments. The papers are unreviewed research records. Start with [the complete volume](editions/2026-12/Continual-Learning-Archive.pdf) or the individual papers below.

## 研究の流れ

最初の手がかりは、現在の予測が完全に一致していても、次に何を学ぶべきかが異なる二つの履歴を作れることだった。そこで、将来の問いに答えるためにどの履歴を区別する必要があるかを調べた。

- **教示の節約**　共有規則を指定した有限環境では、同じ目標を学ぶのに必要な追加教示が4件から1件に減った。規則を経験から推定する場合は、規則が変わった後の誤りも調べた。
- **実発話への転移**　TOPv2で、途中で覚えた役割を次の学習時に使うと、対象の位置を選ぶ正答率は44.74%から76.70%に上がった。一方で全文一致は10.68%にとどまり、五段先まで効果が続くかは判定できなかった。
- **保持と獲得の両立**　8分野の実験で、蒸留は先行分野の忘却を半分以下にしたが、最新分野の損失は許容幅を超えた。過去の原文を使わずに両方の条件を満たす課題が残っている。

## 論文一覧

### I 未来の質問から記憶量を考える

|No.|論文 PDF|研究方法|
|---|---|---|
|01|[Which Histories Must a Continual Learner Distinguish?](editions/2026-12/pdf/01-finite-memory.pdf)<br>どの履歴を区別すれば、未来の質問に答えられるか|有限状態の定理と全数検査|
|02|[The Memory Cost of a Future Relation Across Two Sparse Graphs](editions/2026-12/pdf/02-relative-queries.pdf)<br>後から届く関係を使うには何ビット必要か|確率模型の上界・下界|
|03|[Eighteen Lessons, Fifty-Two Bits and a New Composition](editions/2026-12/pdf/03-constructive-transfer.pdf)<br>18件の教示から初見の合成を解く|構成法・必要十分性|
|04|[When a Shortcut Outlives Its Evidence](editions/2026-12/pdf/04-shared-structure.pdf)<br>共有関係を発見した後、いつ疑うべきか|合成環境・変化の監査・字幕|

### II 古い能力が次の学習に働く瞬間

|No.|論文 PDF|研究方法|
|---|---|---|
|05|[Can a Newly Learned Role Teach the Next One?](editions/2026-12/pdf/05-relay.pdf)<br>いま習った役割は、次の役割の教師になれるか|実発話・学習時の介入|
|06|[Matched Predictions, Different Updates](editions/2026-12/pdf/06-transplant.pdf)<br>現在の予測が同じでも、次の更新は変わるか|線形・二次問題と非線形の対照|
|07|[Why Recovering an Old Name Can Break a New Parse](editions/2026-12/pdf/07-output-competition.pdf)<br>以前の名前を復元すると、なぜ新しい解析を壊すのか|出力層と内部表現の交換|

### III 外部の助けをどこまで重みに残せるか

|No.|論文 PDF|研究方法|
|---|---|---|
|08|[Which Parts of an Old Example Matter for Replay?](editions/2026-12/pdf/08-generative-replay.pdf)<br>再生に必要なのは名前、入力、それとも正解か|生成リプレイの分解|
|09|[Does a Learned Adapter Merger Read the Previous Skills?](editions/2026-12/pdf/09-merging.pdf)<br>学習した統合器は、過去の技能を読んでいるか|アダプター統合・特徴の除去|
|10|[How Much of a Verified Self-Training Gain Survives Tuning the RL Baseline?](editions/2026-12/pdf/10-verification.pdf)<br>検証済みの解を学ぶ利得は、比較相手の調整後に残るか|プログラム検証・3シード|
|11|[Can an Adapter Replace the Evidence for a Personal Memory?](editions/2026-12/pdf/11-conversation.pdf)<br>対話の記憶を重みに移すと、根拠文を置き換えられるか|LoCoMo・質問ごとの再集計|

### IV 獲得と忘却を時点ごとに測り直す

|No.|論文 PDF|研究方法|
|---|---|---|
|12|[What Does a Change of Data Order Measure in Continual Pretraining?](editions/2026-12/pdf/12-order-effects.pdf)<br>文書を読む順番の効果をどう測るか|3構造と事前学習済みモデル|
|13|[A Large Gap to Mixed Training Can Survive Almost No Measured Forgetting](editions/2026-12/pdf/13-exposure.pdf)<br>混合学習との差のうち、どこまでが忘却か|約13億パラメータ・提示時期の介入|
|14|[When Better Retention Costs Too Much on the Latest Domain](editions/2026-12/pdf/14-retention.pdf)<br>旧分野を守るために、最新分野をどこまで犠牲にしたか|8分野・スクラッチ学習|

## 結果を確かめる

- [Lean 4 の形式証明](theory/lifelong/formal/) と [有限環境の実装](theory/research_notes/finite_cl/) は論文集を作成した時点の版。理論の背景と導出は [continual-learning-theory](https://github.com/tamoharu/continual-learning-theory) にも掲載している。
- [集計データ](editions/2026-12/records/tables.json) と [検算出力](editions/2026-12/records/checks.txt) には、追加教示数、学習時の介入による差、質問ごとの正誤の重なり、分野ごとの損失などを収録した。
- [英語原稿](editions/2026-12/papers/) と [参考文献](editions/2026-12/bibliography.json) から、[組版手順](editions/2026-12/README.md#資料と再構築) に従ってPDFを再生成できる。

次の検査はPythonの標準ライブラリで実行できる。GPUは不要。

```sh
cd editions/2026-12
python3 -B audit.py
python3 -B records/verify_theory.py
```

最初のコマンドは保存した集計の算術と判定を検査する。次のコマンドは同梱の付録を展開し、有限環境の例と合成実験を再実行する。Leanの手順は [検査記録](editions/2026-12/records/verification.md) に記載した。

## 収録範囲

2026年12月18日版。研究記録をもとにAIが英文原稿と読書案内を執筆した。14本には同じデータや実験条件を共有する研究が含まれる。各論文で証明、実測、探索的な追加分析とその限界を区別した。

[元資料の対応表](editions/2026-12/records/catalog.json) の paths は研究当時の作業環境での相対パスを示す。公開版には対話や字幕の原文、個別回答、モデル重み、訓練環境一式を含めていない。全モデルの再訓練や元ファイルとの照合には、別途元資料が必要になる。
