#import "../style.typ": *
#show: doc.with("02","Random graphs","The Memory Cost of a Future Relation Across Two Sparse Graphs")
#absbox[Imagine learning pairs of translations among languages, discarding the dictionary, then reading a second dictionary before the test pair is revealed. We analyze a noiseless version in which each language has an independent uniform element of a fixed finite group. A first Erdős–Rényi graph of mean degree at most one can supply a constant improvement in accuracy when combined with an independent second graph. Yet every message of $o(n log n)$ bits gives the same limiting success as discarding the first graph. Storing one representative and one relative element per vertex attains full accuracy with respect to the observed union in $O(n log n)$ bits. The converse couples many latent assignments that share exactly the same first observations, charging the message only once. It includes the critical first graph.]

= A question asked after encoding

Two sparse dictionaries can be useful together when either alone gives only chance accuracy. For example, if both mean degrees are 0.7, each graph has vanishing probability of connecting a uniform pair. Their union has a giant component. The information needed to exploit this change is less obvious. The hidden values themselves require only a constant number of bits per vertex. Could a similarly short description of the observations suffice?

The encoder sees relations, with no absolute labels. It must compress the part of a graph that will interact with later edges. We allow arbitrary codes and unlimited computation. This makes it possible to ask how much memory would help even the best learner.

Information percolation connects graph structure with inference in synchronization (#cite("spin"), #cite("pw")). Work on streaming connectivity (#cite("sw")) considers decisions about graph properties. Graph coding can instead penalize errors on edges (#cite("block")). Our scoring rule rewards recovery of one future relation. The graph itself never has to be reconstructed. This is a distribution-specific question complementary to worst-case memory bounds for continual learning (#cite("memory")).

= Model and main theorem

Let $G$ be a fixed finite group of size $g>=2$. Independently sample $H_1,...,H_n$ uniformly in $G$. Undirected graphs $A,B$ have independent edges of probabilities $a/(n-1)$ and $b/(n-1)$ for fixed $a,b>=0$ and sufficiently large $n$. They are independent of one another and of $H$. Each observed edge reveals its endpoints and $H_i H_j^(-1)$ in a known orientation. Reversal takes the inverse. No commutativity is needed.

The first observer sends a message $S$ from at most $2^q$ possibilities, computed from the labeled graph $A$. The second observer sees $S$, the labeled graph $B$, and a uniform ordered pair of distinct vertices independent of everything else. Write $P_(n)(q)$ for the best probability of predicting the entire relative element, and $P_(n)(*)$ for unrestricted communication. Independent shared coins can be fixed and averaged. The converse below is uniform over the resulting deterministic strategies.

Let $rho(t)$ be the largest solution in $[0,1]$ of $x=1-exp(-t x)$ and put $J(u)=1/g+(1-1/g)u$. All entropies and logarithms below use bits unless marked $ln$.

#rule("Theorem 1.")[If $0<=a<=1$, $b>=0$ and $q_n=o(n log n)$, then
$ lim_(n->infinity) P_(n)(q_n)=J(rho(b)^2), quad lim_(n->infinity) P_(n)(*)=J(rho(a+b)^2). $
If also $a>0$ and $a+b>1$, the minimum message length attaining any fixed fraction $theta in (0,1]$ of the finite-$n$ gain $P_(n)(*)-P_(n)(0)$ above baseline is $Theta(n log n)$.]

== Benchmarks and a sufficient code

Along a path the relative elements telescope. Between components, right multiplication of every hidden element in one component by a common independent uniform group element preserves all edge observations. For a pair in distinct components the relative element is therefore uniform. Optimal success is $J$ of the connection probability, applied to $B$ alone or to the union. Union edge probability is $p_A+p_B-p_A p_B$. Its limiting mean degree is $a+b$.

The sparse random graph facts we use are the following (#cite("er")). At limiting mean degree $t$, the connection probability of a uniform pair tends to $rho(t)^2$. For a uniform vertex, the probability that its component exceeds fixed size $K$ converges to the corresponding total progeny tail of a Poisson($t$) branching process. For two distinct uniform vertices the fixed-cutoff exploration events are asymptotically independent. Indeed the two truncated searches expose bounded numbers of vertices and meet with vanishing probability. Sending $K$ to infinity gives joint tail $rho(t)^2$. These facts also imply tightness of the component of a uniform vertex for $t<=1$, even at criticality.

For each vertex store a component representative in $A$ and the relative element to that representative. This costs at most $n(ceil(log_2 n)+ceil(log_2 g))$ bits. Reconstructing the stars preserves every path product in the union. The code attains full success for each $n$. The remaining question is whether a much shorter code can retain a positive fraction.

= The message and the hidden component offsets

Independently draw uniform $P_i$ and assign one independent uniform $Z$ to each component of $A$. Write $Z_i$ for its value at $i$ and set $H_i=P_i Z_i^(-1)$. Conditional on the graph and all offsets the $H_i$ are independent uniform, as required. On every first edge the observation is $P_i P_j^(-1)$. The message can depend on $A,P$ but cannot see the offsets given $A,P$.

Give the decoder all of $P$ for free. On a second edge, multiplying the observation on the left by $P_i^(-1)$ and on the right by $P_j$ reveals $Z_i^(-1) Z_j$. Define the deficit
$ D_* = n log_2 g - H(Z | P,S). $
The vector $Z$ is indexed by vertices, with equal entries on a component. Conditioning on the graph itself could make its entropy much smaller. We keep that graph hidden.

== Replicating the unobserved part

Draw the component offsets independently $m$ times for the same $A,P$. All replicas induce the same first observations and message. Stack the $m$ draws at each vertex into one symbol of an alphabet of size $k=g^m$. Denote the resulting vertex array by $W$. Conditional subadditivity gives
$ m D_* <= n log_2 k-H(W | P,S)
= D_(n,k) + I(W; S | P) <= D_(n,k)+q, $
where $D_(n,k)=n log_2 k-H(W)$ and $W$ is independent of $P$. The bound charges the message once across all draws. These draws are a proof device. The actual decoder receives a single second graph.

== Bounding the deficit of the replicated array

The unconditional law of $W$ is exchangeable under vertex permutations. Given empirical symbol frequencies $hat(p)$, every ordering is equally likely. A type of size $n$ has at least $2^(n H(hat(p)))/(n+1)^k$ orderings. This follows by sampling from the type frequencies themselves, for which these counts are a most likely type among at most $(n+1)^k$ possibilities. Thus, for a uniform vertex $I$,
$ D_(n,k) <= k log_(2)(n+1) + n bb(E) log_(2)(k hat(p)_(W_I)). $
If the component containing $I$ has size $L$, all $L$ symbols match. Every outside vertex matches with probability $1/k$, whether or not its match is correlated with others. Jensen's inequality conditional on the graph and $I$ yields
$ bb(E) log_(2)(k hat(p)_(W_I)) <= bb(E) log_(2)(1+(k-1)L/n). $

Choose $m=floor(log_(g)(n / (ln n)))$ for large $n$. Then $m$ is asymptotic to $log_g n$, $k=o(n)$, and the first term of the deficit bound is $o(n log k)$. Tightness of $L$ gives $log_(k)(1+(k-1)L/n) -> 0$ in probability. The expression is between zero and one, so its expectation tends to zero. It follows that
$ D_(n,k)=o(n log k), quad D_* <= q/m + o(n). $
In particular $D_*=o(n)$ in Theorem 1. Replacing $L$ by its expectation without truncation would lose the justification at $a=1$.

= Turning entropy into prediction accuracy

Fix the second graph. Order its $r$ components by decreasing size, choose a root in each, and let $U_j$ denote its offset. Write $Lambda$ for the relative offsets along a spanning forest. The map from $Z$ to $(U,Lambda)$ is bijective. The entire second observation follows from $P,B,Lambda$. Since $B$ is independent of $(P,S,Z)$ and the forest has $n-r$ edges, the chain rule gives
$ sum_(j=1)^r d_j <= D_*, quad
d_j=log_2 g-H(U_j | P,S,Lambda,U_1,...,U_(j-1),B). $
Here the entropy is evaluated at the fixed graph. In detail, conditioning on the forest values removes at most $(n-r)log_2 g$ bits from the entropy of $Z$.

For a cross-component query with later component $j$, reveal all earlier roots as an additional advantage. The answer is a bijective function of $U_j$ given this information. Pinsker's inequality and concavity of the square root bound the mean advantage over uniform guessing by $sqrt((ln 2)d_j/2)$. For a component of size at most $K$, the probability $w_j$ of being the later component of the query is at most $2K/(n-1)$. Using $sum w_j<=1$ and Cauchy–Schwarz bounds the total advantage over these components by $sqrt(K (ln 2) D_* /(n-1))$.

Give perfect accuracy when both vertices lie in components larger than $K$, an event $E_K$. A within-component pair of size at most $K$ has probability at most $(K-1)/(n-1)$. Since ordering is by size, all remaining cross-component queries have a small later component. Averaging over $B$ now yields
$ P_(n)(q) <= J(Pr(E_K)) + (1-1/g)(K-1)/(n-1) + sqrt((K (ln 2) D_*)/(n-1)). $
The deficit bound is uniform over encoders. At fixed $K$ the last two terms vanish. Letting $K$ increase gives the baseline limit from Section 2. Ignoring the message attains it.

If the limiting gain is positive and the minimum budget for fraction $theta$ were not $Omega(n log n)$, a subsequence would have ratio to $n log n$ tending to zero. The same converse on that subsequence contradicts the positive limiting improvement. The star code supplies the matching upper bound. #h(1fr) $square$

= Interpretation and scope

The encoder's ignorance of absolute labels is essential. An observer given the $H_i$ could transmit them in $O(n)$ bits, sufficient for all pairs. A first graph already containing a giant component also changes the argument. Membership and relative values for that component alone cost linear space and can aid later queries. We make no small-message equality claim in that regime.

The proof concerns a boundary between phases. Intermediate computation and storage within each phase are unrestricted. It does not provide a training algorithm, the optimal leading constant throughout the memory curve, or a bound on the parameter count of a language model. Its implication is narrower. Even when latent answers have a short description, the evidence available to an encoder may require substantially more space to preserve its future value.

#end("spin pw sw block memory er")[The project’s #raw("graph_bits.md") gives the entropy argument. The recorded Lean development in #raw("ContinualLearning/Memory.lean") includes the small-memory limit and the full-value and budget results. Its finite estimates use a different alphabet cutoff. We use the type bound here. The separate analysis of the general capacity curve is outside this theorem.]
