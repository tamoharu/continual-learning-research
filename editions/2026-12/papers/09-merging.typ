#import "../style.typ": *
#show: doc.with("09","Adapter merging","Does a Learned Adapter Merger Read the Previous Skills?")
#absbox[An updater can improve a merged model by learning a good scale, even if its input contains a detailed history of previous skills. We evaluate this alternative on banks of independently trained low-rank adapters for Qwen2.5-0.5B. A first learned merger improves final exact match by 10.5 to 11.8 points on two difficult settings relative to unscaled regression merging. Multiplying the regression solution by 1.3 surpasses it in both. A second learner reduces general-text divergence, but its accuracy is nearly reproduced by learned module constants. On longer validation streams, a model seeing only features of the incoming skill matches one seeing the accumulated state. We distinguish the existence of a useful correction from the ability to predict it from history.]

= An improvement with two explanations

Suppose a learned update receives the current weights, an incoming task and extensive activation statistics. An accuracy improvement over a closed-form update need not mean the learner has identified which earlier skill is at risk. It may have learned a global correction to the scale of every update. Comparing with an untrained baseline cannot distinguish these accounts.

We study the consolidation step of continual learning. Every new skill is first learned independently from a common base. This choice isolates merging from the quality of the acquisition routine. It also means that a successful merger does not demonstrate faster acquisition by an evolving learner. The question is whether exposing history changes what the learner chooses to write.

Our controls build on low-rank adaptation (#cite("lora")) and regression-based parameter merging (#cite("merge")). We use the latter as a starting point for the learned rule and as a baseline that is allowed to improve during development. We report the stages in experimental order to show how the interpretation changed.

= Skill bank and evaluation

Each procedural skill has 256 support examples and 32 disjoint queries. A query must match the complete output string. We trained Qwen2.5-0.5B adapters independently for 100 steps with rank 16, batch size 16, learning rate 0.0003 and general-text KL weight 10. The 24 layers each expose seven projections. We canonicalized factors using singular value decomposition and recorded leading activation eigenpairs and traces using 64 examples per skill. The bank contains 152 training, 28 validation and 36 evaluation skills. Twelve families supply training instances. Two further families are validation-only and six evaluation-only. Instances are disjoint across splits.

The initial evaluation uses four sequences of nine skills from distinct families. Two harder panels each use two sequences of 18 skills. One contains distinct families and the other repeats each family with different instances. The same 36 evaluation skills participate in several arrangements. Success is mean exact match over all skills after the final merge. Acquisition measures immediate exact match. General-text KL measures drift in nats per token from the original model. We report descriptive ARC-Easy results as a coarse behavioral check.

== The closed-form baseline

For a linear projection let $Delta_s=B_s A_s$ be the change for skill $s$ and $C_s$ the second moment of its inputs. Given input $x$, a merged projection should approximate the individual change $Delta_s x$. Minimizing the sum of expected squared discrepancies yields
$ Delta_*=(sum_s Delta_s C_s)(sum_s C_s)^(-1). $
Indeed differentiating with respect to the merged matrix gives $sum_s (Delta-Delta_s) C_s=0$. The expression assumes invertibility on the working space. We interpolate the full moment with its diagonal using weight $alpha$ on the full matrix. This requires no stored raw inputs once the statistics have been computed.

In the seven-skill validation panel this baseline reached 0.857 against 0.949 for individually selected adapters. The ratio exceeded the preselected 0.90 difficulty screen. We preserved the original panel and added longer and repeated-family sequences, on which validation performance fell to about 0.65–0.73. These harder conditions provide more room to distinguish updates.

= Is a correction reachable?

Define $B$ by concatenating output factors horizontally and $Q$ by stacking $A_s C_s$. With $X=Q(sum_s C_s)^(-1)$ the baseline is $B X$. Varying a smaller kernel $K$ in $B K X$ changes how those rows interact. As a diagnostic, optimize $K$ directly on all support sets, including old ones. This reached approximately 0.95–0.96 on difficult validation settings. Restricting the change to one multiplier per module reached about 0.81. Allowing one multiplier per module and skill reached about 0.89.

These numbers show that useful corrections exist within a constrained space. They are empirical fits with privileged data and provide no statistical upper bound. In particular the learner has to infer a correction for new streams without access to the support sets used by this diagnostic. The strong scalar result motivates a simpler control.

== First learned update

The first merger sets $K=I+f$ with zero-initialized residual output. It uses row-pair Gram features, input statistics and skill membership. A two-layer transformer exchanges information across 168 modules between pairwise networks. The model has approximately 84,000 parameters. We sample training episodes of length two to ten and optimize three queries per skill plus a general-text penalty of ten times KL. AdamW used initial rate 0.001. From 1,099 updates we selected the 600-step checkpoint on repeated-family validation.

The learner substantially improved upon unscaled regression merging on both difficult panels. Yet replacing the features of the accumulated history by those of a different sequence did not reduce the score. As the destination of the update was unchanged, this exchange isolated the input to the learned residual. We then tuned one common output multiplier on validation data. A gain of 1.3 gave higher exact match than the learned residual on every panel.

#tab(("Merger","Nine","18 distinct","18 repeated"),(
("One adapter per skill, selected","0.936","0.936","0.936"),
("Regression, α = 0.99","0.865","0.627","0.563"),
("First learned kernel","0.880","0.745","0.668"),
("Regression × 1.3","0.904","0.793","0.724"),
("Second learned gains","0.918","0.806","0.729"),
("Second learner, inputs hidden","0.917","0.809","0.725")
),[Final exact match. The selected-adapter reference knows which independently trained model to run. All remaining rows serve multiple skills through one merged model.])

= A stronger initialization and a blind control

The second learner starts at the scaled baseline, predicts one gain per module and skill, and pays a general-text penalty of $10 max(0,D_"KL"-0.10)$. This permits changes below the margin. The approximately 89,000-parameter learner is compared with a separately trained version in which all feature inputs are zero. That version can learn module constants but cannot tailor them to observed skill statistics.

#tab(("Panel","Gain over ×1.3","Paired 95% interval","Feature gain"),(
("Nine","+0.014","[−0.001, +0.034]","+0.001"),
("18 distinct","+0.013","[−0.015, +0.049]","−0.003"),
("18 repeated","+0.005","[−0.019, +0.030]","+0.004")
),[Final exact-match differences. The last column subtracts the blind control. Intervals use 5,000 paired bootstrap draws over sequences and then skills within each sequence.])

The desired improvement of 0.10 over the strongest simple comparator was absent. The second learner did reduce divergence from 0.086, 0.097 and 0.105 to 0.061, 0.073 and 0.080. Blind gains produced 0.065, 0.078 and 0.084. ARC-Easy remained between 0.577 and 0.580 for the learned update. Reducing divergence is a useful trade, but the evidence for reading history is weak even on that metric.

= When features start to matter

We introduced longer streams with repeated families. A third gain predictor, approximately 8,000 parameters, combines module-specific offsets, log length and 47 features. It trains on lengths 14–24 with a token-margin loss averaging the worst and average token penalties, plus 0.3 times cross-entropy and a thresholded KL penalty. Training ran for 1,000 steps. Checkpoint selection used two 14-skill and two 36-skill sequences, with 100 skill positions in total.

#tab(("Selection panel only","Final","General KL"),(
("Regression × 1.3","0.639","0.121"),
("Regression, α = 0.999, × 1.3","0.659","0.190"),
("Module constants and length","0.669","0.121"),
("Full feature model","0.725","0.118"),
("Incoming skill and fragility probes","0.726","0.114"),
("Low-divergence variant","0.713","0.041")
),[Exploratory results on the same four sequences used for selection. No held-out evaluation of these checkpoints was completed.])

The incoming-only model sees the new adapter and measures of its sensitivity to perturbation. It lacks accumulated-state features. Its result suggests a skill-specific scaling explanation. The contrast does not establish that old information is irrelevant. The underlying regression solution still aggregates all earlier statistics. The question is whether its learned *correction* needs them.

= Cost and conclusion

The full moment sums alone require storage estimated at about 1.3 times the base model's size. Factor and row storage increase with skill count. Merging took roughly 1.2–1.4 seconds per skill for the second learner, in addition to independent skill training. At this memory scale, retrieving individual adapters by known skill name becomes a serious alternative.

The harder test panels have only two streams each. Selection criteria used validation values, but some test scores were visible during development because the jobs emitted them together. The repeated use of these panels and limited number of independent sequences constrain inference. With those qualifications, the main change in interpretation is clear. A large gain over unscaled merging was reproducible with one multiplier. The stronger learner's remaining accuracy was reproducible with module constants. On the newest validation set, sensitivity to incoming skills remains a plausible source of improvement.

#end("lora merge")[Meta-CL Phase 4 skill benchmark and Phase 4b consolidation, sections 2–7 and 14. The original stream panels and the later selection-only suite are separate. The experiment stops before the planned independent evaluation of the third learner.]
