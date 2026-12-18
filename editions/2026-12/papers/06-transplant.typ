#import "../style.typ": *
#show: doc.with("06","State interventions","Matched Predictions, Different Updates")
#absbox[If deleting part of a model impairs its next update, that component might encode history, training time or a generic scale. We test a directional prediction. With current predictions fixed, transferring the component should switch which old constraint is protected or which new rule is learned. Both reversals occur in controlled linear and quadratic problems. In the quadratic setting the donor is favored in both directions in 99.62% of paired cases, yet a pool of independently estimated rules achieves nearly the same error. In a ReLU network an unrelated same-time component replaces most of the benefit lost to deletion. We distinguish evidence that a learner uses historical information from evidence that a particular recursive mechanism is necessary.]

= A test stronger than deletion

A classifier returns probabilities, but a training rule operates on parameters. Multiple parameter settings may implement exactly the same probabilities. Work on metaplasticity (#cite("meta")) exploits this distinction, and studies of plasticity (#cite("plastic")) examine the ability to change after experience. We ask which particular piece of past information affects the next update.

Let $W$ determine predictions and $M$ denote a component that can vary while all predictions stay fixed. Given histories 1 and 2, hold $W$ constant and expose both $(W,M_1)$ and $(W,M_2)$ to the same new data. Evaluate the updated predictions against both histories. The diagnostic is a crossover. If $M$ only changes a learning rate that benefits both histories equally, transplanting it should not selectively favor the donor. A crossover can establish selective use in the tested architecture, while leaving open whether a simpler statistic suffices.

= Protecting a constraint

For each of 16 binary decisions use two logits from weight matrices $A$ and $B$. Write $W=A-B$ and $M=A+B$. The replacement $A=(M+W)/2$, $B=(M-W)/2$ preserves all margins and binary probabilities while allowing arbitrary $M$. The individual logits can change. The 256 real entries of $M$ are a memory resource inside the parameterization.

Each of five tasks provides two orthonormal rows $X$ in 16 dimensions and a rank-one target $Y$ with squared Frobenius norm two. For a uniform unit vector $z$ in the two-dimensional task coordinates, expected error on $z X$ is
$ R(W)=bb(E) norm(z(X W-Y))^2=1/2 norm(X W-Y)_F^2. $
This integrates linear combinations of the training directions. A zero predictor has unit error. The learner receives the current $X,Y$ and weights. Past data enter the outer training loss and evaluation.

A network with widths 9, 32, 32 and 9 uses inner products of $X$, $X M$ and $X W W^top$ to construct three linear combinations $U,L,R$. It updates
$ W'=W+U^(top)(Y-X W), quad M'=M+L^top R. $
The first $U$ equals $X$ from zero initialization. The initial write to $M$ is thus structurally restricted to a multiple of $X^top X$. It has no direct target. Its training signal comes through future errors. Adam optimized the mean seen-task error averaged over steps for 2,400 updates of 48 sequences. We used five training seeds and 1,024 common unseen evaluation streams.

#tab(("First update","Later updates","Overall","Old four","Newest"),(
("Ordinary","Ordinary","0.3348","0.4185","0.0000"),
("Ordinary","Learned","0.2132","0.2463","0.0808"),
("Learned","Ordinary","0.3348","0.4185","0.0000"),
("Learned","Learned","0.0804","0.0748","0.1029")
),[Lower is better. Ordinary interpolation uses the minimum change and ignores M. The first predictor agrees across conditions to a maximum element difference below 1.2 × 10⁻¹⁶.])

The learned method incurs more newest-task error than ordinary interpolation. To control that difference, we additionally interpolate the final task exactly after each intervention. Error on the first four tasks rises from 0.1117 with the correct component to 0.2539 after deletion and 0.3090 after replacement by an unrelated history. This control equalizes final-task fit only. A hand-designed recursive projection can achieve essentially zero error here because the stored independent constraints fit in the available dimensions.

== Donor-specific protection

Choose orthonormal directions $p,q,r$ and a random sign vector $v$. One history maps $p$ to $v$ and $q$ to zero. The other maps $p$ to $v$ and $r$ to zero. Rotate each training pair by the same random angle so the examples need not display a zero target. Taking $p$ and $v$ as row vectors, the minimum-change predictor is $p^top v$ in both histories. We fix the first predictor even in an additional model whose unconstrained first predictors can differ. Only the common component is transferred.

#tab(("Updater","Source of M","History 1","History 2"),(
("Main","First","0.0127","0.0938"),
("Main","Second","0.0934","0.0127"),
("Main","Cleared","0.1333","0.1341"),
("Separate A and B updates","First","0.0095","0.0953"),
("Separate A and B updates","Second","0.0921","0.0104")
),[Old errors after the same new task and final interpolation. Each arm uses 2,048 paired histories per training seed. Both implementations reversed the protected history across all five seeds.])

The old output function cannot reveal which zero-valued constraint was present. The change in preferred constraint therefore identifies information carried by the intervened component. This argument does not require the two old constraints to be incompatible.

= Learning a new rule from the same lesson

We next separate acquiring a target from protecting an old one. Draw a shared unit direction $a$ and for each task a fresh unit $b$ uniformly from its orthogonal complement. For $x$ uniform on the sphere of radius $sqrt(d)$ define the target $(x^top a)(x^top b)$ with symmetric matrix $A=(a b^top+b a^top)/2$. For a symmetric traceless estimate $W$, normalized mean squared error is $2 norm(W-A)_F^2$. The spherical fourth moment gives expected squared error $2d norm(W-A)_F^2/(d+2)$ and target second moment $d/(d+2)$.

The model receives twelve examples per task at $d=8$. A ridge solution on centered outer products initializes the estimator. A learned matrix update uses the current estimate and a shared matrix to make three residual corrections and write the new state. Outputs freeze after acquisition and are hidden from subsequent updates. Each costs 256 bytes and the shared matrix costs another 256 bytes. Six tasks use 1,792 tensor bytes. Preservation of old outputs is architectural. The test concerns the reduction of new error.

Training used 1,200 AdamW updates with batch size 48 and initial rate 0.003, quartered at 75% and 95% of training. We evaluated five seeds on 2,048 common unseen sequences. An independently trained control truncates gradients across tasks. A stronger control retains all separately estimated solutions and reweights them each time. It has a mathematical reason to work. Since $4 A^2=a a^top+b b^top$, the average of squared solutions reveals the shared direction even without recursively improving each solution.

== A lower bound and its violation with history

Choose orthonormal $a_1,a_2,b$. Construct histories sharing $a_1$ or $a_2$, respectively. Restrict final teaching inputs to the subspace perpendicular to $a_1-a_2$. All lesson labels coincide. Evaluate on the full sphere and hold the prior prediction matrices fixed during transplantation. Denote the two possible final target matrices by $A_1,A_2$. They have squared separation one. Any common estimate $U$ incurs mean normalized error
$ norm(U-A_1)_F^2+norm(U-A_2)_F^2
=2 norm(U-(A_1+A_2)/2)_F^2+1/2. $
The bound also applies after averaging random estimates independent of the hidden choice. The paired test deliberately changes the support distribution. It isolates an ambiguity. Ordinary task performance requires a separate evaluation.

#tab(("Shared matrix","Against target 1","Against target 2"),(
("From first history","0.2588","1.5232"),
("From second history","1.5204","0.2599"),
("Cleared","0.7184","0.7184")
),[Normalized final error. The average matched error is 0.2593. In 99.62% of pairs, averaged over training seeds, both transfers favored their respective donors.])

The independently estimated pool also beats the ambiguity bound with error 0.2718. On the ordinary six-task distribution, mean error on tasks four through six was 0.2676 for multistep training, 0.2891 with truncated gradients, 0.2928 for sequential aggregation of independent estimates and 0.2731 for repeated pooling. The paired improvement over pooling was 0.0054 from unrounded values, below the planned 0.02. The 95% half-widths obtained by varying training seed or evaluation sequence separately were 0.0017 and 0.0026. Neither interval combines the two sources of variation. When the shared direction was redrawn each task, error rose to 0.7706 against 0.5457 without history.

= A nonlinear countercheck

In a 12-input ReLU network with 32 hidden units, scaling a unit's input weights by a positive number and inversely scaling its output weight preserves the entire function. A learned updater could use these scales for memory. Tasks used orthogonal directions $u,v$, four training points $plus.minus u, plus.minus v$ and 32 unseen directions in their plane to predict $abs(x u^top)-abs(x v^top)$.

After four tasks, deletion raised mean squared error from 0.07560 to 0.09736. Substituting scales from an unrelated stream at the same step gave 0.07575. Supplying only step count to a retrained control gave 0.07598. At seven tasks the exchanged condition even had slightly lower error than the original. Most of the apparent deletion effect is compatible with a generic training-stage signal.

= Conclusion

The linear learner remembers which constraint to protect. The quadratic learner uses history to choose between targets agreeing on every current example. In both, an explicitly accessible state permits a controlled exchange. Neither demonstrates that ordinary deep training creates the same representation spontaneously. The nonlinear control shows why an intervention should test the identity of the transferred information and include a donor from the same time point.

#end("meta plastic")[H3 plan, summary, paired constraints, separate-weight variant and ReLU test. M1 frozen evaluation used data seed 7300001. The recorded restart check compared 32 six-step states through a seventh update. The paired tests and nonlinear variants extend the initial design.]
