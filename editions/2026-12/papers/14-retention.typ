#import "../style.typ": *
#show: doc.with("14","Eight-domain pretraining","When Better Retention Costs Too Much on the Latest Domain")
#absbox[A continual learner must preserve old capabilities and still learn from the latest material. We make both requirements explicit in a scratch pretraining study with eight text sources. After joint training on general text, a 23.2M-parameter Transformer sees code, mathematics, scientific articles and case law in succession. Distillation on current inputs lowers average forgetting on the first three specialist domains from 1.472 to 0.658 nats per token. It also raises loss on the last domain by 0.087, exceeding a prespecified allowance of 0.05 in both runs. Replay meets both requirements when past text is available. Repeating an equal number of current blocks does not reproduce the gain. We examine why replay and mixed training reach similar overall losses with different strengths and why a low forgetting score alone can select an inadequate learner.]

= A decision with two requirements

A deployment constraint motivated this experiment. A single model should continue learning after access to earlier documents ends. We would accept a small loss on the newest domain for a substantial benefit elsewhere, but a method that systematically fails to learn the latest material has limited value. A single average hides this decision.

Our previous short runs with pretrained checkpoints made it difficult to observe deterioration after leaving a domain. Here we initialize from scratch and introduce four specialist sources only after an initial phase on general text. We track performance immediately after each stage. We use one rule to decide whether a candidate deserves a larger experiment and an explicit control to study what changes if the access constraint is relaxed.

The comparison builds on current-input distillation (#cite("lwf")), low-rank updates (#cite("lora")) and work on replay and learning-rate design in continual pretraining (#cite("pre"), #cite("warm")). Our goal is to identify which practical requirement each procedure satisfies on this data stream.

= An eight-domain stream

*Data.* The development sample contains 10,485,760 unique input tokens drawn from fixed partitions of the project's Domains v1 corpus. General web, news, books and encyclopedia sources account for 25%, 5%, 10% and 10% of training tokens. The remaining half is equally divided among source code, mathematics, scientific papers and US case law. The sources include FineWeb, Common Pile collections, CC-News, Wikipedia and FineMath. General documents can discuss specialist subjects. The controlled change is the introduction of specific sources.

We take equal prefixes from the two training partitions within each source, preserve document end markers and form fixed blocks of 128 tokens in a vocabulary of 32,768. Each block yields 127 prediction targets. A separate validation sample supplies 32,512 targets per domain. We weight domains equally in the primary loss, even though the web source has five times the training mass of news. We never use the corpus test partitions for this comparison.

*Training.* The 23,204,736-parameter Transformer has six layers of width 384, rotary attention, RMS normalization, gated feedforward layers and tied embeddings. We train from a random initialization with AdamW, moments 0.9 and 0.95, matrix decay 0.1, gradient norm limit one, float32 parameters and bfloat16 computation. We warm up linearly for 5% of 1,280 updates, hold the learning rate at 0.0015 until 80% and decay linearly to 10% of peak. Each step consumes 64 new blocks. At update 640 we save the weights and optimizer state after the general mixture. The continuation has 160 updates per specialist domain, or 640 updates with the same specialist blocks shuffled together for the mixed reference.

*Decision rule.* For method $m$, let $L_m$ be final mean negative log likelihood across the eight domains and $C_m$ final case-law loss. All losses are in nats per predicted token. Against ordinary sequential training $s$, an eligible method must satisfy
$ L_m - L_s <= -0.02 quad "and" quad C_m-C_s <= 0.05. $
These are engineering tolerances recorded in the plan. We apply the rule to each run. We also measure forgetting as the mean final loss minus loss immediately after each of code, mathematics and science. The general mixture has its own common branch point. We do not assign arbitrary acquisition times to shuffled specialist training.

= Interventions and their costs

We freeze a teacher at each specialist boundary for current-input distillation. A teacher-to-student divergence at temperature one is evaluated every eighth position with coefficient 0.5. It requires a teacher forward pass and roughly 89 MiB of stored weights. Other runs restart the learning-rate schedule per domain, penalize squared distance to the general checkpoint with coefficient 0.0005, or freeze that checkpoint and train a shared rank-16 adapter on attention output and feedforward down projections. The adapter has 208,896 trainable parameters and its own optimizer at peak rate 0.003.

The replay reference adds eight blocks per step drawn uniformly with replacement from all completed stages. By the last stage this requires access to 9,175,040 old tokens, 17.5 MiB in 16-bit storage. Replay increases total input by 655,360 tokens, or 6.25%. A matched repetition control instead resamples eight blocks from the 64 new blocks in the same batch. It shares the update count, fresh data and additional input count with replay.

After the first comparison we added the repetition control and a half-rate continuation. We retained the original thresholds and repeated the principal conditions with seed 43 after seed 42. The seeds change initial weights and data order. Both runs use the same documents. The methods repeated in the second run were selected with knowledge of the first.

#tab(("Continuation","Seed 42","Seed 43","Mean","Forgetting","Law Δ","Passes"),(
 ("Mixed","5.332","5.314","5.323","—","−0.033","—"),
 ("Sequential","6.129","6.077","6.103","1.472","0","—"),
 ("Distillation","5.678","5.646","5.662","0.658","+0.087","0 / 2"),
 ("Half rate","6.029","5.967","5.998","1.319","+0.124","0 / 2"),
 ("Repeat current","6.162","6.088","6.125","1.474","+0.019","0 / 2"),
 ("Replay past","5.355","5.339","5.347","0.266","−0.048","2 / 2"),
),[Final losses and per-seed decisions. Forgetting and law differences are means across two runs. Mixed training requires access to future specialist domains. Replay retains earlier inputs. Neither qualifies under the original access constraint.])

= Three ways an apparent success can fail

*Preserving earlier domains at the expense of the latest.* Distillation improves the mean by 0.441 and more than halves earlier specialist forgetting. Yet case-law loss increases by 0.090 and 0.084 in the two runs. Both exceed the allowance. Halving the learning rate improves the mean less and costs about 0.124 on case law. A lower rate alone cannot explain the magnitude of the distillation gain here, though these two settings do not match the actual sizes of parameter updates.

*Retaining little because little was learned.* In the first run low-rank adaptation reduces forgetting from 1.491 to 0.923, but final case-law loss reaches 5.385 against 4.462 for sequential training. Mean loss rises to 6.197. The frozen backbone and a shared low-rank update can constrain acquisition. The run also changes optimizer initialization and rate, so it cannot estimate an isolated effect of rank. Boundary rewarming and the distance penalty reach mean losses of 6.249 and 6.154. These exploratory arms were not repeated.

*Matching the average with a different distribution of errors.* Replay and the shuffled specialist continuation differ by only 0.024 nats in overall loss. The two groups of domains tell different stories.

#tab(("Continuation","General four","Specialist four","All eight"),(
 ("Mixed","6.2710","4.3747","5.3229"),
 ("Sequential","6.5793","5.6266","6.1030"),
 ("Distillation","6.2096","5.1138","5.6617"),
 ("Replay","6.0085","4.6861","5.3473"),
 ("Replay minus mixed","−0.2625","+0.3114","+0.0244"),
),[Equal-domain validation averages. The opposing changes largely cancel. Differences use the displayed rounded values.])

During specialist training replay can still draw from general text. The shuffled specialist reference cannot. Replay also spends additional computation. Repeating current text at the same input budget gives a mean of 6.125, slightly worse than sequential in each run. Thus adding examples from the current batch is insufficient to explain the observed improvement. Our control leaves the content and diversity of historical samples coupled.

= Alternative baselines and external validity

When every source has already appeared before the branch, seed 42 still gives 5.032 for the mixed continuation and 5.738 for sequential training. When all data can be shuffled from the first step, AdamW with cosine decay reaches 5.117 and the delayed decay schedule reaches 4.998. An exploratory joint run using Muon on hidden matrices and AdamW elsewhere reaches 4.938 with different learning rates and decay. These comparisons illustrate the consequences of changing the reference and its access to data.

The development samples of ARC-Easy and HellaSwag remain near four-way chance. Separate scratch runs of approximately 1.3B parameters across four architectures process only 81,920 tokens each along a training path. Those runs establish feasibility of updates and measurement. They cannot test the two-seed findings at scale. Neither condition constitutes training on the full 20-billion-token corpus.

= Conclusion

Among the tested procedures operating without earlier text and in fixed order, none met both requirements. Replay passed in both runs under a different access policy. The next useful target is the specific cost of current-input distillation on the final domain. Varying its strength while matching end-of-domain acquisition would clarify how much of the measured retention survives when the learner has to reach the same level on new material.

#end("lwf lora pre warm")[The Domains v1 data sheet describes source fractions and partitions. The baseline plan records the original thresholds and later controls. Endpoint and stage tables retain individual seeds, extra tokens and validation losses. The two-run statistics exclude the short architecture checks and the one-run joint optimizer study.]
