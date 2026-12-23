# Lean 4 proofs · A–N

The directory letters match the [paper index](../../../README.md). Lean 4.30.0 is pinned in [lean-toolchain](lean-toolchain). B, C, F and J use Mathlib with the dependency versions in [B/lake-manifest.json](B/lake-manifest.json).

From the repository root, with Elan, Git and Bash installed, run

```sh
cd editions/2026-12-23/lean
(cd B && lake exe cache get)
bash check.sh
```

The first command in B fetches dependencies and cached Mathlib artifacts. The check builds B and runs its axiom audit and declaration map. It then checks the other manuscripts, building L's Audit module in a temporary directory for Panel.lean.

## 検証範囲

A〜Nの各フォルダは対応する論文の形式証明を収録しています。Bの主定理への入口は [Boundary.lean](B/ContinualLearning/Boundary.lean)、公理監査は [Audit.lean](B/Audit.lean) です。Lの [Panel.lean](L/Panel.lean) は採点結果から作った数値を入力にします。

Leanで確認できる範囲は、記載した仮定のもとで各命題が成立することです。原データの正しさ、モデルの訓練過程、手証明のみの結果は別途検証が必要です。
