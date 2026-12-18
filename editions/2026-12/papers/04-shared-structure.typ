#import "../style.typ": *
#show: doc.with("04","Structure discovery","When a Shortcut Outlives Its Evidence")
#absbox[How many examples can a learner safely skip after discovering that two skills share a rule? We study binary linear relations among 40 anonymously indexed responses, with three bits per response. A basis learned from twelve complete instances reduced the additional lessons needed for a fixed target from four to one across four prerequisite conditions. An equality-based control matched this result on two families. Only an added cross-operation mixture separated the methods. When the sharing pattern changed, one random check and a restart rule reduced the total lesson count by 6.07% against a within-operation baseline, leaving incorrect answers in 18 of 4,096 later instances. All 64 shifts were detected. Detection and repair of previously stored errors are different guarantees.]

= What can transfer across instances?

An explicit sharing map makes it possible to reuse a coefficient on the first encounter with a task. In this study a learner sees repeated instances of an environment. Each instance changes the values of the rules. The question is which relations among their answers survive. The learner must infer them from the response history. To test the consequences of trusting the wrong relation, we later change the map without announcing the transition.

Work on representation transfer (#cite("trip"), #cite("cao")) motivates the distinction between learning a shared space and estimating a new member of it. We use a small discrete space so that every predicted entry and every two-operation composition can be scored. This allows exact checks of what is known within the fitted family. A prediction can be unique within that family and false in the environment.

= Data and learner

Each instance has five operations H, A, B, C and T on the eight three-bit inputs. The teacher applies a fixed input transformation that optionally flips the leading bit when both remaining bits are one. Each output is an affine map of these features over the binary field. Coefficients are resampled per instance. The first slope of H is nonzero. A fixed random permutation assigns the 40 operation-input pairs to addresses within a series.

The learner receives a 40-bit row $q$ and answer $y$ of three bits. One active address asks for an output. Two active addresses ask for their XOR. H is taught directly. For A, B, C and T, the second address is input 111 of H, A, B and H, respectively. The learner is given addresses, instance boundaries and the XOR observation law. It is never given a coefficient-sharing map or the teacher's feature transform. Addresses stay aligned across instances. The evaluator specifies composition order.

== Incremental representation

Forty independent equations determine an instance's $40 times 3$ truth table $V$. For each of its three columns, eliminate against an ordered basis $D$ of previously observed columns. Append a nonzero residual as a new basis vector. Store the coordinates of each column, taking missing future coordinates to be zero. Old reconstructions are unchanged by a basis extension. Each fully observed instance can thus be reconstructed from its coordinates and the common basis. Growth in instance count still requires storage.

The candidate relations are the rows $q$ with $q D=0$. An additional independent column can eliminate an accidental relation. In a new instance assume $V=D C$. A lesson becomes $(q D)C=y$. Keep only independent rows together with their answers, checking a dependent row for contradiction. A question has a determined answer when its transformed row is in the observed span.

#rule("Proposition 1.")[Let $L$ collect observed rows and $Q$ the target rows. For consistent observations and unrestricted coefficients within the fitted space, define
$ d="rank" mat(L D; Q D) - "rank"(L D). $
Exactly $2^(3d)$ target tables are possible. Each three-bit lesson can distinguish at most eight outcomes. A learner that can choose target rows needs exactly $d$ additional lessons in the worst case.]

*Proof.* For one output column, compatible coordinates form a translate of $ker(L D)$. The dimension of its image under $Q D$ is the nullity of $L D$ minus the dimension of the intersection of the two kernels. Rank–nullity gives $d$. All three columns vary independently. Selecting a target row outside the current span reduces the difference by one. Adding an already known reference to a chosen row leaves this argument intact. #h(1fr) $square$

The rank identity is the transpose of the conditional-rank calculation in #cite("rank"), equation 5. The assumptions about accessible rows and coefficient support matter. A passive stream may repeat dependent rows indefinitely. A narrower teacher family may admit fewer answers. If the true space has dimension $r$ and one observes $n$ independent uniform columns from it, the failure probability for spanning is at most $(2^r-1)2^(-n)$ by a union bound over nonzero linear forms. We use measured coverage in the experiment because the generating procedure constrains H.

= Stationary sharing and a stronger control

Each of 64 series per condition starts with twelve complete instances, including T. Freeze the basis, then draw four fresh instances per series. For each fresh instance, branch from H, HA, HAB and HABC. Supply all eight observations for each prerequisite. Request only missing target rows, beginning with zero and the three coordinate inputs. T is the same realized target across branches. These four costs measure a prerequisite intervention. They are not successive encounters with four independent targets.

#tab(("Target slopes","Learned","Local","Equal outputs","Equal contrasts"),(
("Copy one slope","4321","4444","4444","4321"),
("Within-source mixture","4321","4444","4444","4321"),
("Independent","4444","4444","4444","4444"),
("Changing copy source","4444","4444","4444","4444"),
("Cross-operation mixture","4321","4444","4444","4333")
),[Digits give the four additional lesson counts. Each cell was constant across 256 instances nested in 64 series. The last row was an exploratory follow-up. The local control projects the learned space into separate operation blocks.])

The contrast control equates outputs after subtracting each operation's zero-input answer. Since XORs of slopes can appear as differences within an operation, this simple comparator recovers the savings on both original sharing families. An explanation based solely on learning sophisticated relationships would overstate those findings.

For the follow-up define $Delta_(r)(x)=f_(r)(x) ⊕ f_(r)(000)$. In one series the discovered relation was
$ Delta_(T)(001)=Delta_(A)(100) ⊕ Delta_(B)(100) ⊕ Delta_(C)(010). $
No equality with one source is required. Across series the three target slopes combined one, two and three source contributions respectively. The contrast control still needed three target lessons after all prerequisites. The fitted basis needed one. All stationary learned-space predictions and ordered two-step compositions passed the exhaustive eight-input checks after acquisition. A support check after just six training instances gave 45 correct series, seven contradictions and twelve silent errors on a fresh instance.

*Cost.* The archive uses a six-byte header, $40r$ bits of basis and $3r$ bits per instance before byte packing. For twelve instances the recorded files were 168 bytes at rank 17 and 196 bytes at rank 20. The raw tables occupy 180 bytes. A smaller lesson count need not amortize the basis cost.

= A change that invalidates a stored conclusion

After initial training we rotate the source axes of A within the cross-operation generator. The switch is hidden. In a first experiment we reveal every answer after scoring. With 2,048 post-switch instances, freezing the old rule gives 2,014 incorrect instances, combining all observations gives 86, and starting a separate basis after a counterexample gives 64. Their mean target lesson counts before revelation are 1.00, 2.93 and 1.89. These measure time to the initial decision. Complete feedback makes them unsuitable for measuring total label savings.

In a separate active experiment, each series has 64 post-training instances. The last 32 use the changed structure. Four lessons per prerequisite suffice using local constraints. After inferring T from sharing, request one of its seven remaining inputs uniformly. A discrepancy triggers local completion and a new basis. Continue using local acquisition until four consecutive completed instances fit the developing basis. Predictions that were never confirmed cannot train this basis. No full answer key arrives after scoring. This is a specified intervention under drift, related to selective sampling (#cite("select"), #cite("drift")).

#tab(("Update policy","All lessons","Wrong T","Composition failures"),(
("Within operation","112,640","0","0"),
("Always trust sharing","100,352","2,006","2,006"),
("Check and restart","105,802","18","18")
),[All policies pay 30,720 initial lessons. Errors count later instances with any wrong entry or any wrong ordered two-step composition. The denominator is 4,096 overall and 2,048 after the change.])

The checking policy saved 6,838 lessons and restarted in all 64 series. The 18 incorrect instances were stored before detection and remained wrong after reload. Under the common invertible input transform, two affine rules agreeing at zero and differing in a slope disagree on at least four inputs. A single check among seven can miss the discrepancy with probability at most $3/7$. This is a conditional bound for the specified family. It is no protection against arbitrary changes. For an application requiring zero observed errors the local baseline is preferable here.

= A separate check with noisy annotations

We asked whether repeated evidence could identify a relation in a non-algebraic setting. This check uses different code. We permuted five name-presence columns from 30-second EgoLife JAKE captions and predicted each person's speech-tag indicator. Each predictor conditions on the previous true indicator and zero, one or two name columns. With 16 candidate subsets, predictive probability $(n_1+1/2)/(n_0+n_1+1)$ and uniform initial weights, we update each weight by the pre-update likelihood. The cumulative online mixture probability is the average of the candidate sequence probabilities, so its code length exceeds the best fixed candidate by at most four bits per person. The bound does not apply separately to a frozen test suffix.

We fit on 3,529 intervals from days 1–4 and froze the state for 2,716 intervals on days 5–7. The selected single column matched all five identities. Mean bits per person-interval were 0.642361 for previous speech alone, 0.595877 with the correct identity supplied, and 0.595786 for the mixture. Names were selected after inspecting day one. This is evidence for predictive correspondence under one annotation convention. It does not demonstrate operation discovery from raw video.

= Conclusion

The cost of a missed relation is extra supervision. The cost of an overconfident relation can survive the detection of drift. The clearest evidence for reuse came from the cross-operation contrast, where matching one difference failed. The strongest limitation came from the active stream, where a correct restart failed to restore every old answer.

#end("trip cao rank select drift")[Finite CL discovery. The archived programs for the stationary, shift, complete-feedback, active and caption studies regenerate five JSON reports. Seeds for the stationary families start at 40100, the mixture follow-up at 41200 and the active streams at 45200. No raw captions are included.]
