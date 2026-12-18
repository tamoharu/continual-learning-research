#import "../style.typ": *
#show: doc.with("13","Timing of exposure","A Large Gap to Mixed Training Can Survive Almost No Measured Forgetting")
#absbox[A pretrained Transformer finishes a sequence of three domains with news loss 0.175 nats above an otherwise matched mixed run. Only about 0.0025 nats of this deficit appear after the learner finishes the news segment. Motivated by this discrepancy, we change when the same training blocks arrive. Splitting each domain into four disjoint tranches and cycling through domains reduces the mean gap from 0.0622 to 0.0160 nats per token. The last domain deteriorates by 0.0043. No block is read twice. This exploratory comparison requires control over arrival order and uses a single initialization. Its value is diagnostic. The learner can finish behind a mixed reference even when retention from the end of each earlier segment appears strong.]

= What happened before the first checkpoint?

A continual learner trains on news, then reviews, then encyclopedia articles. At the end we evaluate news and compare the result with a run that shuffled all three kinds of text. A common interpretation of a large shortfall is that later updates erased knowledge the learner once had. That interpretation makes a prediction. News loss should have been appreciably lower at the end of news training than it is now.

Let $S_(d)(t)$ denote the sequential learner's held-out loss on domain $d$ at update $t$, let $t_d$ be its last dedicated update, and let $M_(d)(T)$ denote the mixed run's final loss. Add and subtract the end-of-domain score to get
$ S_(d)(T)-M_(d)(T) = underbrace(S_(d)(T)-S_(d)(t_d), "subsequent change") + underbrace(S_(d)(t_d)-M_(d)(T), "gap at the boundary"). $
This identity needs no assumption about SGD. The second term compares checkpoints with different amounts of training on other domains. It can reflect transfer from other domains into the mixed solution, missed opportunities to adapt at a later stage, or optimizer history. It cannot by itself identify any one cause. The first term is a net change in loss and can hide offsetting changes to individual predictions.

An earlier study in this project found substantial post-domain deterioration in Pythia and promising results from mixing initial weights back into the endpoint. Here we take later documents from the same source pools, control tokenization across four pretrained models and compare the interpolation with a smaller step size. We then use the decomposition to design a timing intervention. Learning-rate schedules and access to previous examples are established concerns in continued pretraining (#cite("warm"), #cite("pre")). We focus on the information that checkpoints can supply before choosing either intervention.

= Two lengths of continuation

We start from public FLA-Hub checkpoints of roughly 1.3B parameters. They use a rotary Transformer, Mamba (#cite("mamba")), gated linear attention (#cite("gla")) and DeltaNet (#cite("deltanet")). We fix the revision and weight digest of each checkpoint. Their earlier training histories are incompletely controlled. All comparisons of procedures start from the same checkpoint within each family.

Documents come from AG News, Yelp Polarity and SQuAD passages after skipping the documents used in the earlier study. We keep documents with identical token sequences across the four tokenizers and insert token 2 between documents, a common convention differing from the Mamba configuration's end marker. Each domain contributes 4,096 separate validation tokens. Overlap with the original public pretraining corpora is unknown.

The short condition uses 8,192 input tokens per domain. Every update processes four blocks of 128 tokens, predicting 127 targets within each block and resetting state between blocks. Each model receives 48 updates. We compare a global shuffle, a single contiguous visit to each domain in forward order, a lower-rate sequential run and post-training weight interpolation. The interpolation combines 75% updated weights with 25% initial weights. The learning rates are $10^(-5)$ by default and $3 times 10^(-6)$ for the smaller-rate control.

We update all parameters with 8-bit AdamW, moments 0.9 and 0.95 and matrix decay 0.01, preserving optimizer state across domains. Parameters are stored in float32 with bfloat16 autocasting. Updates release gradients tensor by tensor without global clipping. We fix the shuffle seed at 42. The long condition restarts the Transformer from its original checkpoint with 32,768 tokens per domain and 192 updates. It includes the short documents and uses the same evaluation texts. It is a length extension of the original experiment.

#tab(("Short condition","Final loss","Gap to mixed","Subsequent change","ARC / Hella Δ"),(
 ("Transformer","2.9978","−0.0066","−0.0683","−3 / −1"),
 ("Mamba","2.7725","−0.0063","−0.1047","+1 / 0"),
 ("Gated linear attention","2.9804","−0.0052","−0.0696","0 / −2"),
 ("DeltaNet","2.8734","+0.0076","−0.0390","0 / 0"),
),[Sequential training. Final loss averages three domains. Subsequent change averages news and reviews. Task differences count changes in total correct answers relative to mixed on 256 development items per task.])

= Short runs reveal ongoing adaptation

Our plan defined a useful forgetting test as one with both a mean deterioration of at least 0.02 on earlier domains and a final mixed gap of at least 0.01. In the short experiment every model improves on each earlier domain after leaving it. The absolute mean gap to mixed training is below 0.008 for all four models. A small rate increases final loss by 0.099 to 0.162 relative to sequential training. Interpolation increases it by 0.023 to 0.046. The apparent benefit of interpolation in the preceding study does not carry over.

These results admit two broad readings. The models might retain domain gains well, or initial changes beneficial to many domains might still dominate. We extended the Transformer experiment before treating the short comparison as evidence of durable retention. The longer setting also allows controls for direction and learning-rate schedule.

= Where the longer run falls behind

#tab(("Long schedule","News","Reviews","Encyclopedia","Mean","Gap"),(
 ("Initial","3.3033","3.2316","2.8450","3.1266","—"),
 ("Mixed","2.6837","3.0335","2.7699","2.8290","0"),
 ("Sequential","2.8582","3.0505","2.7649","2.8912","+0.0622"),
 ("Reverse","2.8029","3.0591","2.7898","2.8839","+0.0549"),
 ("Smaller rate","3.0788","3.1365","2.7986","3.0047","+0.1756"),
 ("Interpolated","2.9076","3.0728","2.7689","2.9164","+0.0874"),
 ("Mixed, scheduled","2.7229","3.0442","2.7742","2.8470","0"),
 ("Sequential, scheduled","2.8979","3.0462","2.7742","2.9061","+0.0591"),
 ("Four cycles","2.7316","3.0343","2.7692","2.8450","+0.0160"),
),[Transformer with 32,768 tokens per domain. Scheduled rows share the reference with warmup and decay. Other gaps use the constant-rate mixture. The cycles comparison was added after inspecting the forward run.])

In forward order news loss moves from 3.3033 to 2.8558 immediately after news and 2.8582 at the end. With rounding, roughly 0.172 of the 0.175 final news gap is already present at the boundary. Reviews deteriorate by 0.0141. The average subsequent change is 0.0083 in forward order and 0.0115 in reverse. Both final gaps exceed the planned threshold, and neither post-domain change reaches 0.02.

A schedule control warms up over 19 updates, holds the peak and decays linearly over the final 38 updates to one tenth of peak. The mean gap contracts slightly, but sequential loss rises from 2.8912 to 2.9061. A poorer mixed reference accounts for the apparent progress. The small-rate control does better on the subsequent-change metric, at −0.0349, and worse on all three final losses than ordinary sequential training.

= Moving exposure without rereading text

We split each ordered domain into four contiguous tranches of 8,192 tokens. The learner reads the first news tranche, then first review tranche, then first encyclopedia tranche. It repeats that ordering with progressively later tranches. Every domain retains its internal order and appears exactly once in aggregate. Initialization, updates, optimizer, peak rate and input blocks stay fixed.

#bars((("One visit",0.062172,"0.0622",rust),("Four visits",0.015969,"0.0160",teal)),[Excess mean loss over the same mixed reference. The four visits use disjoint documents or portions of documents, preserving every within-block prediction target.],max:0.07,wide:23%)

Our exploratory rule required halving the gap while increasing encyclopedia loss by at most 0.02. The gap contracts by $(0.062172-0.015969)/0.062172 approx 74.3%$, with an encyclopedia cost of 0.0043. Most of the gain lies in news. The number of correct ARC-Easy and HellaSwag answers after cycling is 124 and 119, identical in aggregate to initialization. Even equal counts allow changes of individual answers, as in short DeltaNet, where two and four items respectively change correctness against the mixed model.

= Scope of the diagnosis

The intervention changes switching frequency, recency, optimizer history and the amount of other-domain learning before later news blocks. It does not isolate their contributions. It also assumes that later domains can be made available early or that consumption can be delayed. A system required to act on a fixed stream immediately cannot assume either privilege. We retain cycling as a reference where scheduling is feasible.

With one seed and a long run for one model, there is no estimate of generalization across training histories. The robust lesson is a measurement principle. Before assigning a mixed-training gap to forgetting, record performance at the moment each domain ends. A method that perfectly preserves that checkpoint could leave almost the entire news deficit in this example.

#end("warm pre mamba gla deltanet")[The four-model study records the initial plan and successive amendments, input and checkpoint hashes, per-domain trajectories, a fixed-block order check and an endpoint score sheet. The short Transformer restart was checked separately. All reported benchmark answers come from development subsets.]
