#import "../style.typ": *
#show: doc.with("07","Generation","Why Recovering an Old Name Can Break a New Parse")
#absbox[In a controlled semantic parsing experiment, an old binary decision remains at 67.97% accuracy after three further updates. Beneath this stable average, 144 decisions become wrong and 144 become correct. We separately exchange the decoder state and vocabulary rows to identify how old decisions fail. Restoring an old direction recovers 80 of 96 selected failures but allows an old role to displace a correct new name in 480 generation events. Those events come from only 18 utterances. A decomposition of the winning vocabulary score explains how a within-role repair can change which role wins. The results caution against using a probe or a recovered subset as a proxy for whole-output retention.]

= A local repair with a global cost

A decoder may distinguish two names for a familiar role and still choose a name from a completely different role. Conversely, a modification intended to recover the familiar distinction can increase that role's best score even when it should be absent. We examine this interaction in a small generative experiment where the two levels of the decision are observable.

Continual semantic parsing asks how a parser can retain earlier mappings as new examples arrive (#cite("total")). In our controlled version we independently vary conventions on real utterances from TOPv2 (#cite("top")). This makes it possible to swap name mappings without changing the utterance. We study three questions. Where does an initially correct parse first go wrong? Can the lost distinction still be read from an intermediate representation? What happens to ordinary generation when we restore it?

= Protocol

We use utterances from the training partition of TOPv2 v1.1 in weather and music. Each domain supplies a chain of four roles H, A, B and C, and each role has two alternative names. A designed convention combines a span-length feature and an utterance-length-dependent bit by XOR. For H the roles concern a weather attribute and a song name. The conventions make length an informative baseline.

Each chain begins with 16 H examples containing anonymous structure and the correct name. Three stages provide 16 examples each of HA, AB and BC with anonymous parses and candidate name pairs. The main condition receives no extra corrections. Two blocks of conventions with 16 reversals each produce 32 held-out histories after 16 development histories. There are 128 distinct teaching utterances and 379 evaluation utterances. The held-out unit is the convention combination. The utterances have appeared in prior studies, and histories reuse the same initial model.

The reader is a BART-style encoder-decoder (#cite("bart")) initialized through training on 91,598 anonymous parses. It uses width 192, three layers on each side, four attention heads, feed-forward width 768 and a 2,148-token vocabulary. Inference greedily generates up to 72 tokens using only the current reader and utterance. Exact match requires the entire parse through termination. H measures old performance, BC measures new performance and HB and AC measure pairings absent from the teaching sequence.

The reference update estimates a distribution over name assignments using a hand-coded relational model and learned scores. It gives each teaching position equal weight, fits output rows by regression, updates the last feed-forward outputs with six AdamW steps at 0.00035, transports the statistics and refits. Interventions use their own earlier states. Snapshots for diagnostics never enter the ordinary update.

= Identifying the first failure

The reference model correctly generated 1,104 of 2,048 old evaluation events immediately after H. After C it had lost 192 of these and gained 64. Of the losses, 16 occurred before the first name, 80 at the choice of role and 96 at the choice between the two names of the true role. None first arose later. Accuracy fell from 53.91% to 47.66%.

To distinguish vocabulary changes from representation changes, supply the same correct prefix at both time points. For correct row $w_+$ and competing row $w_-$, evaluate the sign of $(w_+-w_-)^top h$ with biases absorbed into the state. Cross the two row sets with the two decoder states. For a lost decision, changing just the rows may reverse the sign, changing just the state may reverse it, or both changes may be required.

#tab(("Previously correct subset","Events","Texts","Rows","State","Joint only"),(
("Lost binary choice","144","7","80","16","48"),
("Lost full parse at name","96","4","32","16","48")
),[Counts of changes sufficient to reproduce a failure under the correct prefix. In neither row did both single interventions independently reproduce a failure. Rows overlap.])

Across all old questions the binary accuracy remained 67.97%. Equal flows of 144 events in each direction concealed the turnover. Correct-prefix selection among all 16 names fell from 65.63% to 55.47%. On the 96-event subset the mean true-minus-alternative margin was +1.14 initially, +0.92 with only the final state, −0.27 with only the final rows, and −0.86 with both. A mean sign change under a row swap is consistent with rows alone explaining just 32 of the 96 individual failures.

== Can a separate readout retrieve the distinction?

Fit a kernel ridge classifier on the 16 H teaching examples per role and evaluate 32 separate questions per role. We center features, divide by the root mean squared distance from the training center and use either a linear kernel plus one or a Gaussian kernel with exponent $-norm(x-y)^2/2$ plus one. The diagonal penalty is 0.1. Decoder probes see the correct prefix ending immediately before the name. The probes are isolated from training and generation.

The fixed linear probe on final decoder features reached 70.31%. Refitting on the same H examples encoded at the end gave 69.53%. Input length alone attained 73.44%. Yet on the 96 selected failures the fixed probe scored 96/96, and length alone scored 80/96. The fixed probe's impressive subset performance is conditional on selection for earlier success. It does not establish superior information across the entire evaluation population.

= Why restoring the old distinction affects another role

Write the two affine scores of a role as $m(h) + d(h)$ and $m(h)-d(h)$. Their mean is $m$, and their signed half-difference $d$ determines the preferred name. Their best score against other roles is $m(h)+abs(d(h))$. Restoring the desired sign by changing direction can raise the absolute margin on other examples.

#rule("A restriction on global repairs.")[If two affine differences $d,d'$ satisfy $abs(d'(h))=abs(d(h))$ for every real $h$, then $d'=d$ or $d'=-d$.]

*Proof.* The product $(d'-d)(d'+d)$ vanishes everywhere. Over the reals it is the zero polynomial and one factor must vanish identically. This leaves room for a repair tailored to a finite set of reachable states. #h(1fr) $square$

The main intervention retains the updated mean row. For roles with both names learned, it replaces the new half-difference by the old direction scaled to the new weight norm. The intercept receives the same scale. Companion controls preserve only the old norm, preserve only H directions, or freeze encoder changes after H.

#tab(("Generation rule","Old H","New BC","Unseen HB/AC","Teacher"),(
("Uniform reference","47.66","37.50","16.84","100"),
("Preserve old direction","49.22","14.84","3.91","100"),
("Preserve old norm","48.44","39.84","16.52","100"),
("Preserve H direction only","50.78","14.06","5.47","100"),
("Freeze encoder after H","47.66","38.28","13.18","100"),
("Direction, labels revealed","49.22","19.53","5.30","100")
),[Percentages. Teacher is the accuracy of the highest-probability name at BC teaching positions. The first three score columns are complete greedy generations. The final arm receives additional supervision.])

The main intervention recovers 80 of the 96 old lower-level failures. On the old set it gains 144 full matches and loses 112 relative to the reference. On the new set it gains 64 and loses 528. The old improvement even changes sign across the two convention blocks. New exact match declines in both.

== A generation-only intervention

We first finish the reference run and then replace only H half-differences by their early directions at the final norms. This post hoc intervention uses a stored weight history and requires no change to teaching or to the other rows. Its outputs agree with the sequential H-only intervention on all 12,128 generations. It restores 80 lower-level old failures, but loses 480 correct new parses across 18 distinct utterances and gains none. In every lost new parse the first changed token is an H name at a position requiring another name. Output competition alone suffices to reproduce these losses in this comparison.

= Decision and limits

No history in any of the 46 tested conditions met all three requirements together, namely at least 40% new exact match, old loss within one point and at least 10% on unseen combinations. We therefore cannot estimate a reduction in examples to that joint threshold. The reference remains the comparison for this experiment. Serialization checks reproduced all 379 single-copy outputs and the next update matched on 137 tensors plus the carried statistics.

The binary choices are artificial, the reader is small and the naming rules deliberately correlate with input length. Repeated scoring of a handful of utterances does not yield thousands of independent observations. The finding is a counterexample to a particular inference. Recoverability from a fixed layer does not guarantee that restoring its old readout will improve the full stream.

#end("top total bart")[Recompression series 62–63. The held-out comparisons use #raw("theta_readout/results.md") and its paired, probe, subset and transplant reports. The post-training swap and selected-subset analyses are diagnostics, separate from ordinary deployment.]
