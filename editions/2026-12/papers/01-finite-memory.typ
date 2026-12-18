#import "../style.typ": *
#show: doc.with("01","Finite memory","Which Histories Must a Continual Learner Distinguish?")
#absbox[Two learners can retain exactly four bits of a seven-bit task and reach different accuracies on its questions. We separate three specifications of a continual learner. For exact responses to arbitrary future queries, the smallest persistent state is determined by the largest number of distinguishable histories at a single time. For independent new information, acquisition beyond the remaining information budget forces a loss of old information. For a stream of ten fair bits we give a sequential code attaining the optimal old-question accuracy of 87.5% subject to perfect answers on the last three bits and seven bits of memory. Whole-history recall is only 12.5%. These results specify which parts of a forgetting effect follow from capacity, the query distribution and the readout.]

= A prediction does not specify an update

Suppose the old loss on a scalar parameter is $a(w-1)^2/2$, with $a>0$. Its unique minimizer is always one. A new task adds $w^2/2$. The joint minimizer is $a/(a+1)$. Two histories with $a=1$ and $a=9$ now demand 0.5 and 0.9. An updater observing only the old minimizer and the second loss must incur absolute error at least 0.2 in one world. The midpoint attains that bound. Retaining curvature would have resolved the ambiguity.

We ask how far this argument extends to arbitrary finite histories. The first issue is what the learner will ever be asked to do. The second is whether error is allowed. The third is how a limited state distributes errors across questions. Our analysis takes the query specification as an input. This lets us give explicit answers without assuming that an optimizer finds an efficient representation.

#cite("memory") study memory for sequential PAC tasks. #cite("cl") analyze the feasible solutions of task histories, where any admissible solution may suffice. We first require one specified answer per history and question, then allow sets of acceptable answers. The exact construction uses the continuation equivalence of finite-state machines (#cite("fsm")). We give its time-indexed form so that memory accounting includes what happens before the last task.

= Exact storage over a finite horizon

A stream has at most $N$ events from a finite alphabet. At time $t$, a history $h$ of length $t$ determines a response $R(h,q)$ to each query $q$. A deterministic learner retains $M_t=U_(t)(M_(t-1),e_t)$ and answers from $M_t,t,q$. Time and the fixed algorithm are free. We count every history-dependent bit carried across steps, including learned weights and caches. Workspace discarded within a step is free. Every future event string of admissible length is possible for every history at time $t$.

Write $h equiv_t h'$ if $R(h w,q)=R(h' w,q)$ for every continuation $w$ of length at most $N-t$ and every query. The empty continuation tests present behavior. Let $K_t$ be the number of classes.

#rule("Proposition 1.")[The minimum fixed bit budget for exact responses throughout the stream is $ceil(log_2 max_(0 <= t <= N) K_t)$.]

*Proof.* Histories sharing a state undergo the same updates under the same suffix. They must agree on every subsequent response. A state therefore contains histories from at most one class, giving the lower bound at each time. Conversely, index the classes separately at each time. If two histories are equivalent, appending an event yields equivalent histories at the next time because each remaining suffix could have been prefixed with that event. The index update is well defined. The empty continuation gives the readout. Reuse the same index range at every time. #h(1fr) $square$

Suppose a stream supplies a string of $m$ bits and then a reset event. Before reset the user may ask for any coordinate. After reset every query returns zero. The final state needs one value, yet the peak requires $m$ bits. One may charge an additional $ceil(log_2 (N+1))$ bits for an internal counter. The construction makes no claim about transition table size.

*Approximate specification.* Let $A(h,q)$ be the acceptable answers. At each time choose a partition such that each event maps each block into one next block and all histories within a block admit at least one common answer to each question. The least possible peak block count is the exact state requirement. A working machine induces such partitions by equality of state. Conversely, a block index and one common answer per query implement the specification. Pairwise intersections alone fail for the three sets ${1,2}, {2,3}, {1,3}$. This is a worst-case deterministic result.

= Capacity and the cost of acquisition

Let $X$ denote the old target, $Y$ a new independent target, and $M_-, M_+$ the state before and after the update. Assume $Y$ is independent of $(X,M_-)$ and that the update uses only the prior state, $Y$ and fresh independent randomness. All information quantities use bits. Define
$ R=I(X;M_-), quad S=B-R, quad G=I(Y;M_+), quad F=R-I(X;M_+). $
The slack $S$ is measured relative to the old target. Physical storage may already be full.

#rule("Proposition 2.")[For a state of at most $B$ bits, the loss of old information satisfies $F >= max(0,G-S)$.]

*Proof.* Data processing gives $F>=0$. Independence and the chain rule give
$ I(X;M_+)+I(Y;M_+) = I(X,Y;M_+) - I(X;Y | M_+) <= B. $
Rearrangement proves the second bound. With an independent fair bit in each task and two bits of state there need be no loss. With one bit of state, replacing the old bit by the new bit attains equality. #h(1fr) $square$

When the new observation carries information about the past, the chain rule still gives $F >= I(Y;M_+ | X)-S >= G-I(X;Y)-S$. The old target can become easier to predict. For example, if the prior state is empty and $Y=X$, storing the observation reduces uncertainty about both. This explains why the sum of two task scores cannot measure distinct bits retained.

Under optimal logarithmic scoring the minimum loss predicting all of $X$ is $H(X | M)$. Its change equals $F$. A binary accuracy measure needs a separate argument. Suppose $X$ contains $m$ independent fair bits. For coordinate errors $p_i$ and their mean $p$, let $h_2$ denote binary entropy. Subadditivity, the fact that a prediction and its error indicator determine the bit, and concavity give
$ H(X | M_+) <= sum_i h_(2)(p_i) <= m h_(2)(p). $
Consequently $m(1-h_(2)(p))$ bits of mutual information are necessary. If the new target consists of $k$ additional independent fair bits decoded with mean error $q$, the two requirements imply
$ m(1-h_(2)(p))+ k(1-h_(2)(q)) <= B. $
The average-coordinate argument is related to random access coding (#cite("nayak")). Finite blocks can admit sharper counting arguments, as in the lossy coding framework of #cite("kost").

= An exact seven-bit experiment

Consider a learner holding seven old bits exactly. Three new bits arrive sequentially. All ten are independent and uniform. The final state has seven bits and must answer all new questions correctly. For any fixed realization of independent coins, each final state specifies one new string and one vector of predicted old answers. At most $sum_(i=0)^d binom(7,i)$ old strings lie within Hamming radius $d$ of this vector. In particular only $2^7$ of the $2^10$ histories can have all ten answers correct. At least seven eighths incur at least one old error. Mean old bit error therefore cannot fall below $1/8$.

*Achievability.* Number old coordinates from 1 to 7. XOR the three-bit indices of all ones. When the result is nonzero, flip the bit at that index. The resulting syndrome vanishes. The three parity columns at indices 1, 2 and 4 form a basis. Four remaining bits thus identify the corrected word uniquely. This is the binary Hamming construction (#cite("ham")). When the first new bit arrives, store those four bits and the new bit. Append the other two on arrival. Exactly 16 of 128 old strings have zero syndrome. Every other string has one incorrect bit after decoding.

#tab(("Old readout","0 errors","1","2","3","Old accuracy"),(
("Keep four coordinates", "128","384","384","128","78.57%"),
("Hamming projection","128","896","0","0","87.50%")
),[Exact counts over all 1,024 histories. Both strategies answer every new question correctly. Missing coordinates in the first strategy are set to zero.])

The Hamming cells all have size eight, so each index is equally likely. Each strategy retains exactly four bits about $X$. Yet their error histograms differ. For a uniform pair of distinct old coordinates the XOR of decoded values is correct with probability $1-(7/8)(2/7)=3/4$ under Hamming projection. Optimizing individual answers did not simultaneously establish an optimum for composite questions.

= Implications and limits

Two guarantees are often compressed into a single retention number. The optimal code loses at most one old bit per history, yet only one history in eight is completely intact. Counting histories is appropriate for a service promising an entire record. Averaging coordinates is appropriate for uniformly sampled single questions. The application must choose.

The bounds assume explicit target distributions and count all persistent side channels. Continuous parameters without a precision bound do not meet the finite-state premise. Exact lookup tables can also require impractical computation. Applying these results to a learned system requires separate estimates of which queries are independent and which are predictable from later inputs.

#end("fsm cl memory nayak kost ham")[Finite CL, sections A–D. Recorded Lean checks cover discrete counting and the sequential embedding criterion. The entropy and approximate-partition arguments are analytic. The enumeration in #raw("finite_cl/check.py") checks both rows of Table 1. The initial example follows the quadratic-loss calculation in the Lifelong information notes.]
