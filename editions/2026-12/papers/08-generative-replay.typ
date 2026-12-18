#import "../style.typ": *
#show: doc.with("08","Generative replay","Which Parts of an Old Example Matter for Replay?")
#absbox[Replay can supply an old input, its task name and its verified answer. We separate these resources on four streams of nine procedural skills in Qwen2.5-0.5B. Distilling a previous model on real old inputs gives 68.8% final exact match. Permuting the supplied names gives 71.2%. Training the learner to model its input tokens and then generating both names and inputs gives 67.2%, recovering 86.0% of the improvement from reference replay. In two shorter development streams, removing verbatim generations leaves a comparable final score. Coverage, extra computation and teacher quality remain confounded. We report where the results depend on the number of examples and why a recovery ratio can be misleading when its reference changes.]

= Replacing the replay buffer one field at a time

A new skill may change predictions on inputs that the learner no longer has permission or capacity to store. Predicting yesterday's output distribution is straightforward if a frozen copy of yesterday's model is available. The hard part may be finding inputs on which those predictions matter. Our first experiment retains real inputs and withholds their labels. Our second removes access to the inputs as well.

Generating past tasks has a long history in language learning. #cite("lamol") train a language model to generate examples, #cite("lkd") study knowledge distillation, and the prompt-conditioned VAE work (#cite("pcll")) combines generative replay and distillation. #cite("marek") examine the capacity and optimization conditions for self-generated replay. Our contribution is a controlled record of which information was available in each arm, including the controls that failed to approach full replay.

= A procedural evaluation

A skill specifies a hidden rule and a synthetic name. Families include applying a cipher, choosing an argument by position and answering a table query. Support and query inputs are disjoint. Each skill has 32 queries. A response counts only if all greedy tokens, including the terminating newline, match the target. The implementation evaluates argmax decisions under correct prefixes. For exact sequence success this agrees with greedy generation because the first incorrect token already determines failure.

The main panel uses four fixed nine-skill streams with 64 support examples per skill. The benchmark partitions rule signatures and synthetic vocabulary into disjoint buckets for training, validation and evaluation. Diagnostic reuse of the same streams means the later comparisons should be read as exploratory, even when the underlying rule instances belong to the evaluation partition.

If $E_(t,j)$ denotes exact match on skill $j$ after step $t$, acquisition is the average of $E_(t,t)$ and final performance $F$ is the mean of $E_(9,j)$ for all nine skills. We also inspect general-text divergence and 200 ARC-Easy questions. These checks provide limited sensitivity to changes in language ability.

== Update and information access

The model uses rank-16 low-rank adaptation (#cite("lora")) on 168 projections. The main replay configuration takes 200 steps per skill at learning rate 0.0003 with batch size 16. From the second skill onward half the batch is reserved for earlier skills. A general-text KL term with weight 10 regularizes drift. The sequential reference uses 100 steps, with no replay half. This matches the nominal current-example exposure on replay steps, while allowing different runtime and supervision.

The labeled reference uses the original support data. To remove labels, freeze a copy of the adapters immediately before the next skill. Decode the teacher greedily on a selected input. At the resulting answer positions penalize $D_"KL"(p_"old" || p_"current")$, evaluating teacher probabilities at each step. A separate hard-target variant imitates greedy strings. The real-input arms are privileged diagnostics.

To remove prior inputs, generate names and inputs from the previous model. In the principal condition the new-skill loss includes language modeling of name and input tokens with coefficient 0.3 in addition to the answer objective. We sample at temperature one. After $t$ skills the implementation draws 128 candidate names and keeps the $t$ most frequent. The algorithm knows the stream length so far. It does not receive the list of old names in this arm.

= A source of supervision that survives name changes

#tab(("Replay material","Acquisition","Final","Seconds/skill"),(
("Sequential reference","0.630","0.103","15"),
("Generated, answer-only training","0.747","0.263","148"),
("Generated, input loss 0.3","0.724","0.672","108"),
("Given names, generated inputs, 0.3","0.752","0.682","111"),
("Old inputs, greedy targets","0.764","0.660","91"),
("Old inputs, teacher distributions","0.760","0.688","101"),
("Old inputs, permuted names","0.780","0.712","102"),
("Original labeled replay","0.780","0.765","84")
),[Main panel with 64 examples. Time is a recorded L4 runtime with two co-resident processes. It is descriptive and includes generation and teacher evaluation.])

Real inputs retained most of their usefulness even when their names were reassigned. Teacher answers in that setting still agreed with support labels about 94% of the time. Some families have distinctive input formats, allowing the task to be inferred from the input. The small improvement from permuting names is comparable to variation between streams. This test offers little support for names being indispensable in this benchmark.

Generating plausible prompts without training on them gave low final scores. In development an early name sampler with only $4t$ draws omitted older skills. Raising the draw count changed a validation stream's score from 0.295 to 0.652 in the weight-one auxiliary condition. We retained that sampling change. The contrast in Table 1 therefore includes choices about coverage as well as the learning objective.

== Which skills account for the gap?

#bars((("Generated • five easier families",78.4,"78.4%",teal),("Replay • five easier families",79.1,"79.1%",blue),("Generated • remaining families",62.9,"62.9%",teal),("Replay • remaining families",75.5,"75.5%",blue)),[Exploratory grouping by prior ease of acquisition. Bars show final exact match. The five families were new operators, positional selection, API calls, rewriting and ciphers.],wide:47%)

Generated replay without supplied names reached 0.698, 0.736, 0.622 and 0.632 across the four streams. Labeled replay reached 0.823, 0.781, 0.743 and 0.712. An additional seed changed adapter initialization, batch order and sampling for the *supplied-name* variant and reference. The supplied-name variant trailed in seven of the eight paired comparisons with a mean deficit of 0.079. These are four sequence designs reused twice. They do not give eight independent draws of task composition.

The generated arm's general-text KL was 0.148 nats per token and ARC-Easy accuracy was 0.591, against 0.150 and 0.593 for labeled replay. With a small probe set, these close scores should not be interpreted as equivalence.

= Is verbatim reconstruction necessary?

With names supplied and input loss enabled, 95% of generated inputs passed the format check and 62% matched an old support input exactly in the main panel. Exact support matches fell from 95% to 45% across replay steps. A match to a held-out query occurred at a reported rate of 0.001. Exact reproduction of support text is therefore a serious alternative explanation and a potential privacy issue.

We tested that explanation in a separate validation diagnostic with two seven-skill sequences. The filter requires the old support set for comparison, so the filtered arm cannot serve as a deployment method without access to old examples.

#tab(("Validation replay inputs","Acquisition","Final"),(
("All generated, supplied names","0.692","0.627"),
("Only nonmatching generated inputs","0.752","0.636"),
("Fresh real inputs from the rule","0.730","0.723")
),[Auxiliary weight 0.3. Fresh real inputs exclude both support and query examples. The three rows are validation results, separate from Table 1.])

At the first replay step 63 of 64 candidates were rejected by the nonmatching filter. The effective old batch was thus substantially altered. Within this small panel, exact duplicates were unnecessary for a similar mean final score. The fresh-input oracle leaves room for better coverage. We cannot attribute the entire residual difference to generation because the teacher's errors and the balance of examples also change.

= Matching the denominator

For support size $N$, write $R_N=(F_N-F_N^"seq")/(F_N^"replay"-F_N^"seq")$. At 64 examples this gives $(0.671875-0.103299)/(0.764757-0.103299)=0.860$, below the 0.90 operational criterion. The absolute gap to labeled replay is about 9.3 points.

At 256 examples the generated method reached 0.886 with acquisition 0.939. Separate reference runs gave 0.128 and 0.902 for sequential and labeled replay. Using these rounded references gives 0.980. The historical combined report reused the 64-example denominator for this row and displayed 1.18. We retain the raw scores and correct that ratio here. The larger-support comparison used one training seed and separately recorded references. It remains descriptive.

= Conclusion

The old model can supply meaningful answers on inputs that exercise a relevant skill. The same model trained almost exclusively to answer may be poor at generating those inputs. In these streams the largest practical change came from training on the prompt and improving coverage together. The cost was a previous-model copy, generation and additional optimization. The strongest open control is a compute-matched, generated-name comparison on fresh families with duplicate filtering audited separately.

#end("lamol lkd pcll marek lora")[JointEq J1 sections E0–E3, frozen Phase 4 skill definitions, #raw("je_j1_pseudo.py") and the stored test and validation reports. The duplicate analysis used supplied names. The four-stream main generated arm received none.]
