#import "../style.typ": *
#show: doc.with("05","Weak supervision","Can a Newly Learned Role Teach the Next One?")
#absbox[An old skill can resolve ambiguity in a new lesson even when it cannot contribute directly at test time. We study this effect in semantic parsing with span boundaries and unordered role names. On TOPv2, allowing an acquired intermediate detector to interpret a second lesson improved downstream span selection by 31.96 percentage points across 24 learners. Disrupting the initial mapping only while acquiring that detector cost 20.12 points after the initial mapping was restored. Full parse accuracy rose from 4.71% to 10.68% with the intermediate detector. In a five-stage extension the last detector remained useful, but the effect of the first intervention was uncertain. We find evidence for transfer through supervision, with substantial limits on the depth and practical value of the effect.]

= Where did yesterday's knowledge help?

Consider a lesson in which an utterance contains a message body and a recipient. The learner sees two spans and the two labels with the correspondence removed. Recognizing the message body lets it label the recipient by exclusion. In a later lesson the same recipient role could help identify an unfamiliar kind of reaction. A final parser could still exploit a recipient detector directly, making it hard to tell whether it helped teach the new role. We therefore evaluate a second readout from which the recipient detector is absent.

Prior work studies continual slot filling (#cite("slot")), the retention of semantic parsers (#cite("total")) and the reuse of components (#cite("comp")). We vary when a prior component is available. The stronger hypothesis is that disrupting an early mapping changes what can be acquired two lessons later, even when all early weights are restored before the second lesson. A weaker explanation is that co-occurrence in the current batch already identifies the missing alignment.

= Two episodes of ambiguous supervision

We use the training and development portions of TOPv2 v1.1 (#cite("top")). An external procedure selects examples using annotated outer roles. Each weak lesson supplies the intent, candidate spans and a multiset of names. A permutation of names across spans remains unknown. The training construction requires access to gold structure. It is a controlled test of incomplete annotation, and does not estimate annotation savings in natural conversations.

*Initialization.* For each seed 663200–663223 sample 16,384 fully annotated utterances from 28,314 eligible utterances. Candidate intermediate roles are excluded throughout the initial trees. We maintain the ordinary parser and an independent detector of familiar outer roles H. The detector uses normalized 1,152-dimensional span features from three layers of a fixed MiniLM encoder. With span features $X$ and indicator targets $Y$ it accumulates $X^top X$ and $X^top Y$, solving
$ W=(X^top X+0.15 I)^(-1) X^top Y. $
The learner carries the sufficient statistics until compilation. Original utterances are unavailable to the next acquisition stage.

*Stage A.* For each of five intermediate names, give eight weakly labeled utterances containing a familiar role and the intermediate role. Match names to spans by maximum total compatibility, assigning unseen names zero initial score and resolving ties with seeded order. Using the resulting assignments, train new regression columns for previously unseen names with the same ridge penalty. Discard the utterances. The intermediate component now consists of names and five coefficient vectors.

*Stage B.* Present eight lessons for each of seven new intents, 56 in total. They contain the intermediate role and the new target role. One intent, UPDATE_REMINDER, provided just one example meeting the strict exclusion rule. Seven more were sampled allowing additional intermediate roles. We restore the base detector in all conditions. Append intermediate scores when enabled, solve the assignment and write the inferred role locations to the parser. The intermediate detector participates in teaching. The ordinary parser has not already been trained to emit these A roles during the intermediate stage.

#rule("The identifying comparison.")[During stage A, cyclically reassign the names attached to familiar detector scores. Restore the original names before stage B. At test time retain only the new B column for the location diagnostic. The early intervention can influence this score through the learned intermediate state without supplying a familiar answer at test time.]

= Measurements and controls

The diagnostic uses 459 development utterances in six eligible intents. The scorer specifies the correct intent, the target name and the outer candidate spans. From the freshly acquired B column before compression, select the span with the highest mean word score. A correct occurrence suffices. The detector for A, the earlier H scores and other output columns cannot help. The deployment measure is exact match of the complete parse from text alone, including nesting. It covers 3,341 development utterances in seven new intents, including the diagnostic subset. New-intent rates average within intent and then equally across intents and learners.

The four diagnostic contrasts corrupt H only at stage A, replace H with within-batch evidence, block A at stage B, or rotate A's names at stage B. The within-batch method iteratively estimates name-span similarity from other utterances. We required each gain to exceed or meet five points with positive simultaneous lower endpoints. We resampled learners and utterances within intent in paired draws, using 4,096 replicates and seed 663280. Intents stay fixed. All learners share a data pool and evaluation split.

#tab(("Intervention","B assignment","B location","Full parse"),(
("Use both mappings","76.81","76.70","10.68"),
("Rotate H when learning A","57.37","56.59","6.72"),
("Co-occurrence alone for A","67.49","66.48","7.96"),
("Block A when learning B","44.00","44.74","4.71"),
("Rotate A when learning B","46.39","42.81","6.01"),
("Reveal stage A alignment","77.02","77.08","10.95"),
("Reveal stage B alignment","100.00","91.75","11.77")
),[Percentages for eight examples per intermediate name. Assignment is measured on teaching examples. Location is the restricted six-intent diagnostic. Full parse uses seven intents. Privileged alignment rows quantify residual error.])

= Which intervention changes acquisition?

The four paired location gains, in the order specified above, were 20.12 [13.87, 26.36], 10.23 [3.98, 16.47], 31.96 [25.72, 38.20] and 33.89 [27.65, 40.14] points, with simultaneous 95% bands. The smallest contrast compares two ways to infer A from the same examples. Seventeen of 24 learners favored the original H assignment over the co-occurrence control. Each of the other contrasts was positive for all 24 learners.

The usefulness of H depended on the amount of intermediate supervision. With one, eight and 32 utterances per intermediate name, B location scores were 66.48%, 76.70% and 76.78%. Under the stage A co-occurrence control they were 46.54%, 66.48% and 73.12%. The advantage at 32 examples was only 3.66 points. This pattern is compatible with a prior mapping resolving ambiguity that repeated within-batch evidence can eventually resolve too.

*Full parses.* Retaining A during B training improved exact match by 5.97 points [4.29, 7.65] over blocking it. An exploratory analysis attributed 63.77% of this improvement to REACT_MESSAGE. Excluding that intent reduced the gain to 2.52 points. UPDATE_REMINDER had zero exact matches under the main method. On 9,732 old utterances, accuracy changed from 24.84% to 24.52%, a difference of −0.32 [−0.40, −0.23]. The recorded tolerance for old-task loss was one point.

The intended application required 40% exact match. Even with stage B alignment revealed, only 11.77% were correct. Intent accuracy stayed at 58.79% across arms. The restricted probe locates a real effect that accounts for only part of the failure of the complete parser.

== What must persist?

The five intermediate coefficient vectors use 23,040 bytes at single precision. The initial detector equations averaged 5,517,120 bytes and the compiled detector 208,704. The final reader averaged 46,999,320 tensor bytes, excluding the frozen base, dictionaries and temporary memory. The number of stored names can grow.

A separate process loaded the intermediate state and the 56 current lessons for three learners. A filesystem restriction denied access to earlier utterances, their stored features and evaluation materials. Each resulting reader matched the originally saved reader in all tensor entries and attributes. This is a state sufficiency check on three runs. It adds no independent performance samples.

= A longer chain attenuates the initial effect

To test greater depth we prepended three roles, forming K → J → I → H → A → B. We could not extend forward from B with enough eligible examples. Twenty-four new learners received 8,192 initial utterances, then 32, 32, 32 and 40 weak examples for J, I, H and A, followed by 56 for B. Eligibility and initial training differ from the two-stage study. Only within-study effects have a controlled interpretation.

#bars((("K used to teach J",52.70,"52.70",blue),("J used to teach I",55.23,"55.23",blue),("I used to teach H",52.39,"52.39",blue),("H used to teach A",52.51,"52.51",blue),("A used to teach B",33.82,"33.82",rust),("No interruption",56.78,"56.78",teal)),[Final B location accuracy (%) after blocking the indicated link once. Each bar starts at zero. The first four interruptions have much smaller effects than removing the immediate teacher.],max:60)

Blocking the last link cost 22.95 points [14.89, 31.01] using unrounded estimates. Blocking the first cost 4.08 [−3.98, 12.14]. The 144 learner-intent pairs with any changed training assignment after the first intervention declined in count across the chain from 142 to 81, 45, 34 and 31. In those last 31 the conditional difference averaged 18.95 points. Multiplying by 31/144 explains the aggregate. The subset is selected after intervention, so this identity is descriptive.

A co-occurrence-only method at the final stage reached 57.60%. Moreover, in a separate component analysis, keeping only name presence and candidate spans reached 58.91%. Preserving only alignment differences propagated the initial intervention to 94 pairs but achieved just 48.22%. A longer causal path need not improve learning.

= Boundaries of the result

An audit of the prerequisite schedules found no opportunity for two consecutive uses of a newly acquired role in 78 of 144 pairs in the relevant condition. A separate search across 120 orders found no repeated reduction in required teaching examples that reproduced in both development halves. Restricting the intent predictions and output vocabulary to the tested system also placed a 37.85% ceiling on exact match. Opportunity, acquisition and output coverage each matter.

The experiments establish two-stage reuse under a designed correspondence rule. They do not establish indefinite improvement, acquisition of the alignment procedure itself, or generalization to completely unseen role combinations. The development split had prior use. The official test remained outside these comparisons.

#end("top slot total comp")[Growth Q6–Q9, especially #raw("relay_chain.md"), the saved #raw("relaychain.json") and the five-stage Chain results, breadth and opportunity audits. The five-stage comparisons use the same development intents as the two-stage study.]
