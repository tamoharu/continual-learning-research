#import "../style.typ": *
#show: doc.with("03","Exact transfer","Eighteen Lessons, Fifty-Two Bits and a New Composition")
#absbox[Can a learner use an acquired rule to interpret its next lesson while retaining every old answer? We construct five operations on three-bit inputs. After five direct lessons the learner sees only differences between outputs, including outputs it has never been shown. It recovers the complete family in eighteen lessons using exactly 52 persistent bits when the teaching schedule and sharing pattern are known. Each additional independent column already learned reduces the cost of acquiring a fixed target by one lesson. Holding the observed values fixed while removing the sharing guarantee eliminates this saving. We also give a larger order-independent update and show how calibration transfers the rules across a second input representation. The results isolate what can follow from a specified structure before asking how that structure could be learned.]

= The old rule as part of a teacher

If a lesson gives only the difference between a new output and an older output, a learner can use its old rule in two ways. It can evaluate the rule on an unseen input to interpret the lesson. It can also reuse a coefficient that the old and new rules share. The first resolves an ambiguity in the target's absolute value. The second reduces the number of independent observations needed to determine the entire function. We will separate the two effects.

Shared representations reduce sample requirements in lifelong learning (#cite("balcan"), #cite("cao")). A further question is whether independently acquired functions can be executed in a new order (#cite("comp")). We build a finite instance in which these questions have exact answers. A cost of this precision is that an external designer specifies the syntax and the pattern of shared coefficients. A separate experiment in this collection studies unknown sharing.

= Observations and hypotheses

Inputs and outputs are three-bit vectors. All sums in the construction are bitwise XOR, denoted $⊕$. Write $x_1$ for the most significant bit. A single unknown bit $s$ chooses the feature map
$ phi_(s)(x)=(x_1 ⊕ s x_2 x_3, x_2,x_3), quad
 f_(r)(x)=b_r ⊕ z_1 u_(r 1) ⊕ z_2 u_(r 2) ⊕ z_3 u_(r 3), $
where $z=phi_(s)(x)$. Multiplication by a bit selects either zero or the vector. The map is its own inverse. Although the input dependence can be nonlinear, a known $s$ makes the coefficients linear unknowns.

#tab(("Operation","Intercept","Column 1","Column 2","Column 3","Parent"),(
([$H$],[$b_H$],[$h_1$],[$h_2$],[$h_3$],"Direct"),
([$A$],[$b_A$],[$g_1$],[$a_2$],[$a_3$],"H"),
([$B$],[$b_B$],[$d_1$],[$g_2$],[$d_3$],"A"),
([$C$],[$b_C$],[$c_1$],[$c_2$],[$g_3$],"B"),
([$T$],[$b_T$],[$g_1$],[$g_2$],[$g_3$],"H")
),[Repeated symbols refer to the same memory location. A parent supplies a reference value for a lesson and need not share any coefficient with its child.])

There are 17 free three-bit vectors, of which $h_1$ must be nonzero. All other coordinates can take any values independently, including coincidental equalities. A question names an operation or a nested expression such as $T(A(x))$. The interpreter knows parentheses and evaluation order. It receives no intermediate outputs. The experiments never teach an expression as a whole.

= The update and an exact storage bound

*Lessons 1–5.* Read the outputs of H at 000, 001, 010, 100 and 011. If $e_i$ is the unit vector in direction $i$, the first four lessons give
$ b_H=f_(H)(0), quad h_i=f_(H)(e_i) ⊕ b_H. $
The fifth resolves the feature choice because
$ f_(H)(011) ⊕ b_H ⊕ h_2 ⊕ h_3=s h_1. $
Since $h_1$ is nonzero the two possibilities are distinct. At this point $f_(H)(111)$ can be computed, although it has never been taught.

*Lessons 6–17.* For each of A, B and C in that order, present the four inputs 000, 001, 010 and 100. With parent $p(r)$ the observed vector is
$ y_(r)(x)=f_(r)(x) ⊕ f_(p(r))(111). $
Compute the parent value $v$ from the current state. Store $b_r=y_(r)(0) ⊕ v$, then $u_(r i)=y_(r)(e_i) ⊕ v ⊕ b_r$. The parent cancels when estimating a column from two lessons. Its value matters for the intercept. After acquiring A, its unobserved output at 111 becomes the reference for B.

*Lesson 18.* Read $y_(T)(0)$ and cancel $f_(H)(111)$ to get $b_T$. All three remaining columns already occupy their final locations. This last update leaves the first four operations unchanged.

#rule("Proposition 1.")[For this schedule with externally available time and questions restricted to acquired operations, exactly 52 bits of fixed persistent storage suffice and are necessary for exact answers over all allowed worlds.]

*Proof.* The equations recover the true coefficients by induction on the parent order. At zero and the three basis inputs the feature map is the identity, so the intercept and column updates are exact for both possible values of $s$. Each write sets a previously free location. Structural induction on the nesting depth establishes correctness for arbitrary finite compositions. Seventeen three-bit registers plus the selector bit suffice. The clock identifies the registers already acquired.

For the converse, all singleton answers determine the intercepts and columns by evaluating zero and unit inputs. H at 011 determines the selector. Thus all $2 dot 7 dot 8^16$ worlds require different final answers. The ceiling of the base-two logarithm is 52. A byte-aligned file needs seven bytes. Counting an internal step number adds at most five bits. #h(1fr) $square$

== A worked pair of unseen queries

Take $s=1$. Encode each vector as an integer from zero through seven. In intercept-first order let H, A, B, C and T have rows $(5,4,2,1)$, $(1,3,6,4)$, $(3,1,5,2)$, $(6,6,2,7)$ and $(2,3,5,7)$. Then H maps 111 to 110. The final lesson is 100, yielding intercept 010. Executing A then T maps 100 through 010 to 111. Reversing the operations maps 100 through 001 to 101. A learner collapsing the two orders into one output must fail at least one query.

= How much does an earlier skill save?

Clone the state immediately after H, HA, HAB and HABC. Teach the same T on each branch using the same parent H and input order. Do not feed branch results back into the main sequence. If $j$ independent target columns are known, the remaining functions number $8^(4-j)$. A three-bit answer has eight outcomes. With a target-independent schedule, fewer than $4-j$ lessons cannot identify all possibilities. The prescribed order achieves the bound because it reveals the intercept and then the missing columns in reverse column order, starting with column three.

#tab(("Acquired before T","0 lessons","1","2","3","4","Minimum"),(
("H","0","1","2","4","8","4"),
("HA","0","2","4","8","8","3"),
("HAB","0","4","8","8","8","2"),
("HABC","0","8","8","8","8","1"),
("Disjoint, any branch","0","1","2","4","8","4")
),[Number of the eight target inputs with a logically determined answer. A correct guess earns no credit. Each row starts from its own clone.])

The disjoint model assigns three independent columns to T. Even if we choose the same numerical values, an observer without the equality constraint cannot exclude a world in which only the first target column differs. Both worlds agree on the lesson at zero. The lower bound is conditional on a hypothesis family. More history alone does not imply a shorter lesson sequence.

= Two extensions and their costs

*Unordered lessons.* For each input-map hypothesis write a direct observation as $a_(s)(r,x) W=y$. The row selects the intercept and active columns. A relative observation XORs two such rows. Retain an echelon basis of the augmented equations for each surviving hypothesis. A zero left side with nonzero right side rejects the hypothesis. To answer a direct query, reduce its row. A zero residual gives the answer by the same row operations. For a nonzero residual there is a null vector of the observed system that changes the queried bit, so a unique answer cannot be certified by that linear system. Require agreement across surviving systems. The implementation can conservatively abstain on a composition whose intermediate value is unknown.

The extended representation reserves three extra columns for the disjoint control. With 20 variables, three response bits and two hypotheses, a triangular matrix, right sides and validity flags need at most $2(1+20 dot 21/2+20 dot 3)=542$ bits, serialized in 68 bytes. This is an upper bound for a different protocol. It also supports explicitly replacing a variable by eliminating its old value before adding the new constraint. Retracting an erroneous old observation may require information already discarded.

*Change of coordinates.* Suppose a second input channel uses $P phi_(s)(x)$ for an unknown invertible binary matrix $P$. If H's column matrix $U_H$ is invertible, three second-channel H lessons suffice since $P e_i=U_H^(-1)(f_H^((2))(e_i) ⊕ b_H)$. This adds three lessons and nine matrix bits. Converting via $phi_s^(-1) P phi_s$ lets the original interpreter run on the second channel. A singular anchor can hide a direction. The implementation refuses that calibration.

= Verification and conclusion

The fixed implementation checked acquired singleton answers and ordered pairs throughout 18 steps in 130 worlds. The unordered tests used a worked example and 64 further parameter draws with both selectors and both sharing schemes. The channel test exhausted all $7 dot 6 dot 4=168$ invertible matrices for one anchor. These finite checks supplement the general induction. They do not enumerate the entire family.

The construction records an exact possibility result. A learner can use a prior function both to reconstruct missing supervision and to reduce how much remains to learn. The example also pays for this ability in its assumptions. The sharing map, legal inputs and composition rule are supplied. The state can encode reversible information about old lessons, so discarding the lesson files offers no privacy guarantee.

#end("balcan cao comp")[Finite CL construction. The programs #raw("fixed.py"), #raw("check.py") and #raw("channel.py") implement the three checks. The general finite-state Lean development concerns a separate abstraction. The proofs here are analytic.]
