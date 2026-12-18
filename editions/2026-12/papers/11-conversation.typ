#import "../style.typ": *
#show: doc.with("11","Conversational memory","Can an Adapter Replace the Evidence for a Personal Memory?")
#absbox[When someone asks about a previous conversation, a language model may have seen every relevant utterance during training. Will it connect the right fact to the question without seeing the conversation again? We compare four adaptations of an 8B model to an untrained model with and without the supporting utterances. On 56 held-out LoCoMo questions, the validation-selected adapter answers 21 correctly, compared with 9 without training and 48 with the evidence supplied. Twenty-six of the 27 additional correct answers with evidence come from single-evidence questions. Warm-started self-distillation and supervised refinement tie at 21 answers but disagree on eight correctness judgments. A separate failure occurs on questions requiring several details, where even the model given the evidence often returns an incomplete list. These two findings call for different tests of memory.]

= From a remembered answer to a remembered relation

A dialogue mentions two fantasy shows. One is an old favorite. The speaker is excited about starting the other. After training on both associations, a model gives each title in response to the question about the other one. Both strings are available to the decoder. The hard part is assigning them to the events that made each title relevant.

We encountered this exchange while inspecting the failures of a system trained to internalize conversations. The practical target was demanding. At inference, a single adapted model should answer questions as accurately as a model handed the relevant utterances. A comparison against an untuned model measures improvement, but leaves the distance to that target unknown. A comparison with a retrieval system would conflate the value of the text and the probability of finding it. We therefore supply the evidence directly to one control and keep the test questions fixed across all conditions.

We draw conversations and official questions from LoCoMo (#cite("locomo")). We use low-rank adaptation (#cite("lora")) and study a warm-start variant of self-distillation (#cite("sdft")). The experiment follows earlier work in this project on reverse divergence and memory retrieval. Here the corpus, initialization, divergence direction and scoring procedure change together. We analyze this experiment separately and ask two questions. Where is the shortfall relative to supplied evidence? Does a privileged teacher improve upon additional supervised training with the same question inventory?

= What was available to each model?

*Data.* We use 185 memory windows containing 645 distinct utterances. The training pool contains 413 question–answer pairs, 402 paraphrases and 645 utterance reconstruction examples. The 1,460 examples contain extensive deliberate repetition of facts. Generated questions were reviewed for referents and evidence, and near matches to evaluation questions were filtered using the existing protocol. Holding out a question permits its supporting fact to occur in training. Our estimates concern new ways of asking about material available to the learner.

*Base and controls.* We freeze Qwen3-8B with NF4 double quantization and bfloat16 computation in non-thinking mode. The unadapted control receives the question alone. The evidence control also receives the relevant memory text without a gold answer. Both controls use the base model. The evidence control measures performance with privileged context under this particular generation instruction. It can still omit details or misread the question.

*Coverage then refinement.* We fit rank-16 adapters with scaling parameter 32 on all three training sources. We train for up to six epochs at learning rates $10^(-4)$ and $5 times 10^(-5)$. Validation token F1 selects a checkpoint from the higher-rate run. We branch twice from this checkpoint. Each branch uses the same 815 QA and paraphrase examples for two epochs at $2 times 10^(-5)$. The first continues supervised fine-tuning (SFT). The second gives the teacher both memory text and a training example answer. The student sees only the question. Removing utterance reconstruction at this stage avoids asking a short-answer teacher to reproduce whole turns.

For a student-generated prefix $z_(<t)$, question $q$ and privileged training context $e$, the forward divergence compares
$ sum_v p_(T)(v | e,q,z_(<t)) log frac(p_(T)(v | e,q,z_(<t)), p_(S)(v | q,z_(<t))) . $
The sum runs over the vocabulary. We compute it in chunks of eight sequence positions. The teacher starts from the same trained adapter and tracks student parameters with an exponential moving average of update weight 0.01. Rollouts use temperature 1 and at most 48 tokens, with no initial positions masked. Both branches use batches of one with eight-step accumulation and a sequence limit of 1,024. A comparison of updates does not equate their computational cost.

*Selection.* On 35 validation questions, F1 was 0.404 and 0.389 for the two coverage runs, 0.410 for supervised refinement and 0.402 for distillation. We retain supervised refinement as the primary model. We show every candidate to make the small selection margin visible. The semantic test scores play no part in this choice.

= Evaluation and uncertainty

Sixty unused official questions were fixed before training. A source audit before output review identified two person mismatches and two cases with inadequate textual evidence. We apply those exclusions to all six conditions. The remaining 45 category-4 questions form the single-evidence stratum (E1). Eleven category-1 questions form the nominal multi-evidence stratum (E2). Eight of these eleven were judged to require multiple pieces of evidence. We report this stricter subset as a diagnostic. The study omitted a planned repeat of 115 older questions before generating the new predictions.

A single Codex grader saw anonymized conditions and assigned correct, partial or incorrect labels. Only fully correct answers count. There was no independent human adjudication. We report percentile intervals from 10,000 resamples of questions and use paired resampling for differences. These intervals condition on one training seed (17), the observed conversations and a single grader. Questions from the same conversation may covary. The protocol required matching or exceeding the evidence control's point estimate on E1, E2 and their union. We did not set an equivalence margin.

#tab(("Condition","E1 / 45","E2 / 11","All / 56","Accuracy, % [95% CI]"),(
 ("Question alone","8","1","9","16.1 [7.1, 26.8]"),
 ("Coverage, higher rate","19","3","22","39.3 [26.8, 51.8]"),
 ("Coverage, lower rate","16","0","16","28.6 [17.9, 41.1]"),
 ("Supervised refinement¹","19","2","21","37.5 [25.0, 50.0]"),
 ("Forward distillation","19","2","21","37.5 [25.0, 50.0]"),
 ("Supplied evidence","45","3","48","85.7 [76.8, 94.6]"),
),[Full-credit answers. ¹ Selected by validation F1. The first stage has one more correct answer on the test set. Replacing the selected model after seeing that result would change the selection rule.])

= Where does access to the conversation help?

The selected model falls 48.2 percentage points below supplied evidence, with paired interval $[-60.7,-35.7]$. The E1 gap alone is 57.8 points. The evidence control answers all 45 E1 questions correctly. Resampling this stratum yields an endpoint interval of zero width, an artifact of resampling a sample without failures. The one-answer difference on E2 has a paired interval for student minus control of $[-27.3,0.0]$ points.

#tab(("Comparator","Both","Selected only","Other only","Neither"),(
 ("Question alone","5","16","4","31"),
 ("Higher-rate coverage","20","1","2","33"),
 ("Forward distillation","17","4","4","31"),
 ("Supplied evidence","21","0","27","8"),
),[Correctness overlap with the selected model. This descriptive reanalysis pairs the archived grades by question. “Neither” includes partially correct responses. Each row sums to 56.])

The overlap reveals two qualitatively different ties. Distillation and supervised refinement have identical aggregate scores in both strata, yet four successes move each way. Their paired overall difference is zero with interval $[-8.9,10.7]$ points. On the eight stricter multi-evidence questions every condition scores one correct. The second tie occurs where the evaluation has little power to distinguish even the two controls.

*Evidence of fitting.* In the first stage mean training negative log likelihood falls from 2.429 to 0.330 over six epochs. During supervised refinement it falls from 0.0098 to 0.0026 while validation F1 declines in the second epoch. Distillation has finite losses and teacher parameter changes at all 204 updates. These checks rule out a stationary teacher due to missed updates. They leave open whether gradients emphasize the relevant distinctions.

*Two failure modes.* The swapped television titles illustrate incorrect binding. In another case a five-year surfing duration appears in response to a question about four years of basketball. These examples were chosen after inspection and provide no estimate of prevalence. In contrast, the evidence control receives partial credit on eight of eleven E2 answers. A request for hobbies, for instance, can elicit just two items from a longer list. All 360 generations across the original questions and conditions ended with an end token before the 64-token cap could force truncation. An instruction favoring short answers is a plausible contributor. We did not vary it.

= Implications and limits

The study isolates a large gap on single-evidence questions even after substantial fitting. A useful follow-up would hold the candidate answers fixed while crossing people, events and dates, then test whether a model follows the changed relation. For lists, the first check should be whether explicit enumeration instructions improve the evidence control. The two interventions target different failures and need separate held-out questions.

The experiment covers one set of memories. It does not measure retention after subsequent days, general ability after adaptation, or the accuracy of a deployed retriever. The strongest conclusion is local. In this setting the adapter learns enough to answer additional questions, yet all its correct answers remain inside the set answered successfully from supplied text. Changing the refinement objective alone gives no detectable aggregate improvement.

#end("locomo lora sdft")[The LoCoMo follow-up is recorded in the oracle study report, checkpoint selection files, semantic item grades, paired comparisons and training diagnostics. The paired table is an archival reanalysis. Conversation text and individual generated answers are excluded from the companion data. The earlier EgoLife protocol uses different questions and is excluded from all totals.]
