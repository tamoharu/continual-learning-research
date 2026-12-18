#import "../style.typ": *
#show: doc.with("12","Continued pretraining","What Does a Change of Data Order Measure in Continual Pretraining?")
#absbox[How can a small development experiment reveal interference without rewarding a model for learning very little? We hold the training blocks fixed and compare sequential with shuffled exposure after a common initialization. In three small models the sequential schedule raises final held-out loss by 0.368 to 0.412 nats per token. Reversing the order preserves the sign. Distillation reduces forgetting, and replay reduces it further at additional cost. Yet scores on two multiple-choice tasks remain close to chance. Starting from a pretrained Pythia-1B moves those scores above chance and reveals a different ambiguity. Two schedules with similar aggregate task scores exchange correct and incorrect answers on 23 of 256 science questions. We report the controls that led us to track acquisition, subsequent loss and individual predictions separately.]

= A baseline has to reveal both learning and loss

Suppose a learner arrives at its second domain with very little knowledge of the first. It can appear stable simply because there was little to lose. A learner can also improve on the first domain relative to initialization while giving up most of the improvement observed immediately after training there. Neither a final average nor a single measure of change identifies both cases.

Our development study grew out of experiments on skill transfer where opportunities to reuse earlier skills were scarce. We turned to next-token prediction to obtain many scored targets from unmodified text and to expose the same learner to controlled shifts. Continued pretraining research has examined schedules, rewarming and access to previous data (#cite("warm"), #cite("pre")). We ask which contrasts are large enough to serve as a test of future updates on a local machine. The order experiment and a subsequent pretrained-model experiment answer different parts of this question.

= Matching the inputs

We take news articles from AG News, reviews from Yelp Polarity and encyclopedia passages from SQuAD. We discard task labels, remove normalized exact duplicates across domains and partition documents by hash. A byte-level tokenizer with 4,096 entries is fitted on the initial documents only. We append end markers and form fixed blocks of 128 tokens. Each block contributes 127 next-token targets. The order of blocks can change without changing any of these within-block prediction pairs. An early dense run used an inconsistent tail rule and was excluded before comparing models.

The initial 2,097,152 tokens mix the three sources in approximately equal proportions. We then save the weights and AdamW state. Every primary continuation processes another 1,048,576 tokens from each source, once each. All domains have already appeared at the branch point. This is a test of changing proportions among familiar domains. Held-out loss uses 32,768 tokens per domain. We use seed 42 throughout and compare within each model.

The dense rotary Transformer, a small state-space model using structured state-space duality, and a Transformer selecting two of four experts have 4.26M, 2.71M and 10.75M parameters. All use four layers, width 256 and tied embeddings. Expert routing uses an auxiliary balancing weight of 0.01. Each update consumes 64 blocks. We use bfloat16 autocasting, AdamW with moments 0.9 and 0.95, matrix decay 0.1, norm clipping at one and peak rate 0.001. The initial 256 steps warm up for 10% of training and then maintain the peak rate. Continuations undergo 384 updates with a common cosine decay to one tenth of the peak.

*Measurements.* Let $ell_(d,t)$ be held-out negative log likelihood in nats per target token for domain $d$ at step $t$. For the sequential order let $t_d$ be the end of that domain's block of updates. We report the final equal-domain mean $L$, the order gap $G$, and forgetting $F$ over the first two domains $P$,
$ G = L_"seq" - L_"mix", quad F = 1/2 sum_(d in P) (ell_(d,T)-ell_(d,t_d)). $
A positive $G$ favors access to the shuffled continuation. A positive $F$ records deterioration after local acquisition. A mixed stream has no comparable single acquisition time. We leave its $F$ undefined.

= Changing order, schedule and access to old inputs

#tab(("Model","Mixed","Sequential","Gap","Reverse gap","Forgetting"),(
 ("Dense","4.2271","4.6259","+0.3987","+0.3149","0.5493"),
 ("State space","4.2203","4.5886","+0.3683","+0.2875","0.5479"),
 ("Mixture of experts","4.1362","4.5480","+0.4118","+0.3321","0.5448"),
),[One initialization per architecture. The forward order is news, reviews, encyclopedia. Reverse order has a separately shuffled mixed reference. Gaps use unrounded losses. Forgetting is for forward order.])

Each gap crosses the planned 0.02 threshold for examining the reverse order. Reversal also produces a substantial gap, though the magnitudes are smaller. Reversal changes which domain receives the largest learning rates. It cannot separate a domain effect from the stage of the schedule.

We consider three forward interventions. Rewarming restores the peak after a short warmup at each boundary, retaining optimizer state. A Learning without Forgetting variant (#cite("lwf")) freezes a copy at each boundary and adds 0.5 times the old-to-new distribution divergence on current inputs. Replay appends eight blocks sampled with replacement from past text to each batch of 64 new blocks. It requires historical access and 393,216 extra input tokens. Distillation requires a teacher pass on 3,145,728 tokens. The time costs of these interventions differ even when optimizer step counts agree.

#tab(("Continuation","Dense","State space","Experts"),(
 ("Sequential","4.626 / 0.549","4.589 / 0.548","4.548 / 0.545"),
 ("Boundary rewarming","4.800 / 0.828","4.747 / 0.814","4.739 / 0.854"),
 ("Distillation","4.469 / 0.248","4.416 / 0.236","4.390 / 0.242"),
 ("Replay","4.325 / 0.136","4.323 / 0.176","4.228 / 0.110"),
),[Final loss / forgetting, lower is better for both. Memory and auxiliary computation differ by row. The experiment cannot estimate a cost-matched benefit of historical content.])

Rewarming worsens both quantities in all three models. The last domain can still benefit. Dense encyclopedia loss falls from 4.473 to 4.347 while news rises from 4.675 to 5.005. Distillation reduces forgetting by more than half. Replay has the lowest average loss among these four sequential conditions and remains above the mixed comparison.

*How sensitive is the reference?* Delaying cosine decay to the last 20% of the shuffled continuation improves dense, state-space and expert losses by 0.048, 0.057 and 0.039 respectively. These shifts are smaller than the respective order gaps in Table 1. This descriptive comparison only measures the change on the mixed side. The sequential interaction with this schedule was unmeasured here. An exploratory all-data mixture from random initialization also benefits from delayed decay in each architecture. It has access to all domains at every stage, so we keep it separate.

= When public scores are too coarse

On fixed development samples of 256 ARC-Easy and 256 HellaSwag questions, dense sequential training yields 26.17% and 22.27%. The scorer chooses the answer with the highest mean token log probability. Uniform guessing averages 25% with a standard error near 2.7 points under independent draws. A CPU float32 check of dense sequential gives 66 and 57 correct, matching an independent single-question scorer. The original GPU bfloat16 evaluation gives 67 and 57. Differences of one item are a poor basis for method selection here.

We therefore examine two pretrained initializations on the same source splits, Pythia-1B (#cite("pythia")) and Qwen3-0.6B-Base (#cite("qwen")). Each model uses its own tokenizer, 32,768 new tokens and 8,192 validation tokens per domain. Ninety-six updates process four 256-token blocks each. We update all parameters using 8-bit AdamW, a constant rate of $10^(-5)$ and matrix decay 0.01 without global clipping. The new protocol changes several variables. Its value is a within-model comparison on a stronger starting point.

#tab(("Pretrained model","Mixed","Sequential","Forgetting","ARC change","Hella change"),(
 ("Pythia-1B","3.002","3.084","0.133","−1","+2"),
 ("Qwen3-0.6B","3.090","3.141","0.086","0","+3"),
),[Losses in each model's own tokenization. Changes count correct answers under sequential training minus mixed, out of 256 per task. Different tokenizers preclude a direct ranking of the losses.])

Pythia begins at 48.05% and 47.66%. On reviews its loss moves from 3.277 initially to 3.165 immediately after reviews and 3.273 at the end. The final improvement over the initial model is tiny. Almost the entire local gain disappears. Meanwhile the one-answer ARC difference comprises 11 gains and 12 losses, and the two-answer HellaSwag difference comprises six gains and four losses. Small net changes conceal substantial turnover. Raising the rate fivefold drives even mixed loss above its initial value. We rejected that setting as a way of amplifying forgetting.

= What the measurement supports

The most useful outcome is a set of checks on a future claim. Measure the adaptation achieved before the next domain arrives. Compare later deterioration with the initial baseline. Inspect paired answers and the effect of changing the reference schedule. In an exploratory Pythia analysis, mixing a quarter of the initial weights back into the final model closes about 48% of the forward gap. This requires access to initial weights and may merely shrink updates. It motivates a matched smaller-rate control on fresh data.

The studies use one seed, limited corpora, and development questions that may overlap public pretraining data. Architecture sizes and computation differ. We have established measurable order sensitivity under the specified streams. Whether an update that improves this measurement enables useful forward transfer requires an independent test of later learning.

#end("warm pre lwf pythia qwen")[The three-domain pretraining plan, 39-row score sheet, per-stage losses and independent scoring check document the small-model comparison. The scale study supplies native-tokenizer scores, paired responses, restart checks and interpolation results. Reversals and derived weight averages are not independent training seeds.]
