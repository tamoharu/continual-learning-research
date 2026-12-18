#import "../style.typ": *
#show: doc.with("10","Verified programs","How Much of a Verified Self-Training Gain Survives Tuning the RL Baseline?")
#absbox[We compare distillation of verified solutions obtained with demonstrations and repair against reinforcement learning from unassisted generations. On 120 held-out Dafny tasks the initial gap is 20.2 percentage points in pass\@1. Raising the reinforcement learning rate fourfold reduces the gap to 8.1 points, with a task-bootstrap interval of 3.8 to 12.4 points. A separate 458-task DafnyBench subset shows a 5.8-point gain. Supervision on well-formed failures or on unassisted successes alone gives much lower performance in single-seed controls. In Verilog, distillation trails the original baseline by 1.9 points. The residual Dafny gain concerns a complete training pipeline with additional search and verifier access. It does not identify a universal advantage of a training objective.]

= A comparison that changed during evaluation

A model can obtain useful supervision from a verifier in two different ways. It can update a policy from outcomes on its current samples. It can also use examples and feedback to find a passing program that the unassisted policy rarely produces, then learn that program from the plain prompt. A difference between these pipelines may reflect access to new successful trajectories, the objective used to learn them, or an optimizer barely moving in one arm.

We initially investigated weighted policy updates using assisted samples. The simpler supervised comparison became central when it performed well on Dafny. We retain that sequence of decisions because the apparent effect changed substantially after the first comparison. The central question is how much of the gap survives stronger baselines and controls that remove either correct verification or access to help.

Filtered self-training is established in problem solving (#cite("rest")). Prior work investigates verification-guided search and reinforcement learning for Dafny (#cite("tan")). We focus on the sensitivity of the observed advantage across rates, sources of demonstrations and verification domains.

= Three rounds of learning

We use Qwen2.5-Coder-7B-Instruct with low-rank adapters of rank 16 and scaling parameter 32 (#cite("lora")). Each of three rounds schedules five iterations of 28 tasks. A quarter of the task mix is allocated to replay when available. The training procedure may consult retained material. Evaluation uses the current model and plain task prompt without a demonstration bank or repair.

Dafny requires adding proof annotations while preserving the original program. After extraction we check insertion-only edits, reject prohibited constructs, verify the required obligations and audit the result. Verilog uses simulation against testbenches. Testbench acceptance is conditional on coverage. These domains differ in what counts as a successful sample.

*Unassisted policy update.* The Dr.GRPO baseline samples from the plain prompt, uses binary pass rewards and constant token normalization. We label it A0. The initial learning rate is $10^(-5)$. The two additional Dafny settings multiply it by four and eight.

*Verified distillation.* A1 combines eight plain samples with eight assisted samples per task. The assisted path retrieves a demonstration from a bank of the model's own passing solutions and allows one verifier-guided repair turn. Passing candidates provide supervised targets under the plain prompt. Training keeps the original rate. The 16 initial samples do not equalize search cost because a repair can invoke another generation and verification.

The rollout temperature is 0.8, top-p is 0.95 and the generation cap is 2,048 tokens. Repair uses temperature 0.2. The update configuration uses AdamW, minibatches of 16 sequences, a 96,000-token cap per iteration and a disjoint forward-KL anchor. A controller can roll back an update if the probe KL exceeds 0.025 or the truncation rate exceeds its base value by more than 0.10. No reported arm triggered rollback.

== Endpoints and decision rules

After the last round we generate eight samples per held-out problem at temperature 0.8. For $n$ problems and binary verifier outcomes $v_(i j)$ the estimator is
$ hat(p)_1 = 1/n sum_(i=1)^n (1/8 sum_(j=1)^8 v_(i j)). $
This is average single-draw success. Counting tasks with at least one success among eight draws answers a different question. We use 120 held-out problems per domain, and evaluate 458 difficult tasks from DafnyBench (#cite("db")) with four draws per problem. A separate VerilogEval v2 endpoint uses 155 valid tasks.

Training seeds vary rollout sampling, ordering and adapter initialization. For each task we average paired differences over the three seeds, then resample tasks with replacement 10,000 times, using seed 20261205. The 95% intervals condition on the observed seeds, split and bank construction. The original pilot contributes the first seed. Before the final additional rate runs the recorded decision rule required a mean gain of at least four points, a positive interval lower endpoint and consistent signs in all seeds. This last rule was chosen after earlier results were available.

= Absolute performance and adjusted effects

#tab(("Domain and method","Seed 1","Seed 2","Seed 3","Mean"),(
("Dafny • A0 original","8.8","10.2","10.5","9.8"),
("Dafny • A0 ×4","24.0","22.0","19.9","22.0"),
("Dafny • A0 ×8","24.6","—","—","24.6"),
("Dafny • A1 verified","29.8","33.8","26.5","30.0"),
("Verilog • A0 original","16.3","16.4","15.9","16.2"),
("Verilog • A1 verified","15.3","14.1","13.5","14.3")
),[Held-out pass\@1 in percent. The corresponding unadapted model scores were 1.8 for Dafny and 10.1 for Verilog. Differences below were calculated before rounding.])

#tab(("A1 minus comparator","Points","95% interval"),(
("Dafny, original A0","+20.2","[15.6, 24.9]"),
("Dafny, A0 ×4","+8.1","[3.8, 12.4]"),
("Hard DafnyBench, A0 ×4","+5.8","[4.1, 7.6]"),
("Dafny, A0 ×8, seed 1 only","+5.2","[−0.9, 11.0]"),
("Verilog, original A0","−1.9","[−3.4, −0.3]"),
("VerilogEval v2, original A0","+0.6","[−0.5, 1.6]")
),[Paired task bootstrap. The single-seed comparison is a sensitivity check. A rate multiplier applies only to the policy baseline.])

Raising the baseline rate fourfold improved Dafny performance by 12.1 points [8.6, 15.8], accounting for about 60% of the initial gap. Paired residual differences were 5.83, 11.77 and 6.56 points. On the hard benchmark they were 5.29, 6.50 and 5.73. Both comparisons met the final rule. With 24 samples per held-out task the estimated single-draw difference was also 8.1 points [4.4, 11.9].

At eight times the original rate the first-seed improvement of A0 over its fourfold setting was 0.6 points [−3.6, 5.1]. It did not meet the rule for replacing the comparator. On hard DafnyBench it lost 2.6 points [−4.6, −0.6]. This sparse scan does not locate a global optimum. The direct A1 comparison at the highest rate remains inconclusive on the 120 tasks.

= Is the learner only acquiring format?

Dafny verification requires output in a constrained format. A successful intervention might teach only how to insert annotations. We therefore trained on assisted outputs that passed structural checks but failed proof verification. We attempted to match example counts by task and iteration. A second control retained verified targets but generated 16 plain samples without demonstrations or repair. Both use the supervised loss.

#tab(("Seed 1 supervision","Training targets","Held-out pass\@1"),(
("Assisted, verified","1,033","29.8%"),
("Assisted, well formed but failed","991","1.1%"),
("Unassisted, verified","156","4.0%")
),[Training targets after applicable caps. The experiment did not include the fourth cell of a full factorial design, unassisted well-formed failures.])

The two paired gains were 28.6 [22.4, 35.2] and 25.8 [19.9, 32.0] points. The format arm produced 94.4% well-formed outputs in the 24-sample diagnostic, but only 1.0% of these passed. The corresponding rates for verified distillation were 78.4% and 37.5%. Formatting alone cannot explain this comparison.

The second control changes the number and diversity of correct examples. Before the token budget, assisted search supplied 1,440 successes across 183 training problems, compared with 156 across 47 in the unassisted run. Neither this contrast nor subsequent distillation identifies a causal effect of retrieval ranking alone. On the frozen model, retrieved versus random same-round demonstrations with repair differed by 2.4 points [−1.8, 6.6]. On hard DafnyBench, programs up to 1,000 characters accounted for 93% of the recorded first-seed improvement over the original baseline.

= Update magnitude and earlier measurement failures

#tab(("Final probe KL","Seed 1","Seed 2","Seed 3"),(
("Dafny • A0","0.0010","0.0012","0.0011"),
("Dafny • A0 ×4","0.0027","0.0027","0.0033"),
("Dafny • A0 ×8","0.0039","—","—"),
("Dafny • A1","0.0040","0.0046","0.0034"),
("Dafny • no assistance / format","0.00035 / 0.0019","—","—"),
("Dafny • guided / weighted RL","0.0011 / 0.0026","—","—"),
("Verilog • A0","0.0105","0.0129","0.0127"),
("Verilog • A1","0.0088","0.0123","0.0132"),
("Verilog • guided / weighted RL","0.0063 / 0.0088","—","—")
),[Mean token divergence from the base on 32 probe tasks. Each slash lists separate arms. Matching a scalar divergence cannot equate the changes in function.])

The small divergence of the original Dafny policy motivated the rate check. A near match in the first seed at the highest rate is informative but cannot replace the missing seeds. All principal arms stayed within two points of the 87.8% base score on 164 greedy HumanEval tasks. This is a restricted check on general code generation.

Two early screens clarify why we required both plain evaluation and informative verifier feedback. In an interactive-program pilot with a different model, a 79.0% assisted pass rate fell to 11.1% when exact copies were excluded. In a kernel-generation pilot the strict verifier accepted only two of 1,235 generations. These studies informed task selection. We did not pool their rates with the two code domains.

= Conclusion

Three observations survive the controls. Tuning the reinforcement learning baseline removes most of the original Dafny advantage. A smaller gain remains on two Dafny evaluations. Well-formed failures alone fail to reproduce it. Verilog gives no corresponding advantage under the original rates. Because tuning was asymmetric, only one model family was used and assisted search had extra opportunities, these results cannot establish a general domain interaction or superiority at equal verification cost.

#end("rest tan lora db")[Continual HW stage-one study, surgical controls, three-seed confirmation, final learning-rate check and dose-response audit. The initial interactive and kernel studies used different models and criteria. All test estimates here concern unassisted inference unless explicitly labeled.]
