# A programmed point in a quantum random oracle

Sample a uniform function $H:X\to Y$ and an independent uniform $s\in X$, with $X$ finite and $Y$ a finite additive group. Fix $c\in Y$. Give the adversary coherent access to $H$ in the first experiment and to $G=H[s\mapsto c]$ in the second. Its initial state and operations are fixed before the draw. The hidden set is $\{s\}$ and the public auxiliary input is unit. Sampling counts an outcome even when $H(s)=c$. The map from $(H,s)$ to a world is injective, and the proof checks its total mass and agreement off the hidden point. [Sampling theory](../assets/Point_Oracle.thy)

On query $i$, the oracle acts linearly by $|x,y\rangle\mapsto|x,y+H(x)\rangle$, or with $G$ in the changed experiment. The two registers are compatible parts of an arbitrary quantum memory. The adversary starts in a normalized pure state and can perform mixed-state operations. It makes $d>0$ sequential queries, interleaved with $d+1$ nonempty, contractive, trace-preserving Kraus maps. An orthogonal projector $P$ gives the final acceptance probability. In the separate finding experiment, a private log coherently records membership in $\{s\}$ at each query. Measuring whether the log differs from its initial all-false state defines $p_{\rm find}$. Its output is a single bit. [AFP definitions and proof](https://isa-afp.org/entries/Oneway2Hiding.html)

The terminating theorem `o2h_theorem.mixed_o2h_term(1)` gives the absolute acceptance gap $\Delta\le 4\sqrt{(d+1)p_{\rm find}}$. The local theorem `point_adversary.forced_point_finding` proves that a lower bound $0\le e\le\Delta$ implies $p_{\rm find}\ge e^2/[16(d+1)]$. The fixed consumer independently states the adversary interface, the two acceptance probabilities and the finding experiment. Its `check_point_interface.three_query_example` gives $p_{\rm find}\ge 1/4096$ for three queries and gap at least $1/8$. Getting an upper bound on $p_{\rm find}$ for a particular scheme requires a separate argument. [Reduction](../assets/Programmed_Point.thy) · [Consumer](../assets/Check_Programmed_Point.thy)

## Replay

Use the Linux x86-64 Isabelle2025 distribution and the full AFP archive dated 2025-07-07. The conference artifact uses Isabelle2024. The later AFP entry packages its dependencies and supplies the theory used here. Both versions give the factor four in the terminating absolute-gap theorem. [Isabelle2025 distribution and checksums](https://isabelle.in.tum.de/website-Isabelle2025/dist/) · [Dated AFP archive](https://isa-afp.org/release/afp-2025-07-07.tar.gz) · [Heidler and Unruh, CPP 2025](https://doi.org/10.1145/3703595.3705887) · [Conference artifact 2.0](https://zenodo.org/records/14278513)

From the skill directory, run the following once. Set the temporary directory on a volume with room for the unpacked toolchain, AFP and Isabelle heaps.

~~~sh
work=$(mktemp -d)
curl -fL https://isabelle.in.tum.de/website-Isabelle2025/dist/Isabelle2025_linux.tar.gz \
  -o "$work/isabelle.tar.gz"
curl -fL https://isa-afp.org/release/afp-2025-07-07.tar.gz -o "$work/afp.tar.gz"
(
  cd "$work" || exit 1
  sha256sum -c <<'CHECKSUMS' &&
3d1d66de371823fe31aa8ae66638f73575bac244f00b31aee1dcb62f38147c56  isabelle.tar.gz
172d5cfd9bc4f4755d3dbccba7a0461e39efebd8324feb0138741923ffd7f962  afp.tar.gz
CHECKSUMS
  tar -xzf isabelle.tar.gz && tar -xzf afp.tar.gz
) &&
python3 scripts/check_o2h.py --isabelle "$work/Isabelle2025/bin/isabelle" \
  --afp "$work/afp-2025-07-07/thys" --cache "$work/heaps" --negative
~~~

The script checks the prover version and the full AFP source tree, sets a private Isabelle user directory, rebuilds the local theories, and reads the consumer's proof-dependency report. The first build checks the upstream session chain. A subsequent run can reuse it from the same cache. Omitting the cache starts a fresh temporary one. The `--negative` run first checks the genuine theorem, then replaces the point update with a constant function and requires an Isabelle proof error at `off_point_agreement`. Both builds use the same consumer. [Replay script](../scripts/check_o2h.py) · [Isabelle session](../assets/ROOT)

The consumer checks the kernel's transitive proof-oracle report. In this release its sole entry is `Types_To_Sets.cancel_type_definition`, the HOL library's implementation of the local typedef rule in `src/HOL/Types_To_Sets/local_typedef.ML`. Acceptance relies on that logic extension, Isabelle/HOL and the pinned toolchain. The consumer rejects proof admissions and additional proof oracles. On the recorded eight-thread Linux run, building the upstream sessions from the distribution's HOL heap took 8 minutes 6 seconds. [Isabelle local typedef rule](https://isabelle.in.tum.de/website-Isabelle2025/dist/library/HOL/HOL-Types_To_Sets/Types_To_Sets.html)

## Author assignment

In a disposable directory, run `python3 scripts/check_o2h.py --prepare-author "$work/Attempt.thy"`. Give the author this file, the sampling theory, the frozen consumer and the published theorem. Have them complete `forced_point_finding` from `forced_point_gap`, account for nonnegativity when squaring, and justify division for every supported depth. Replay with `--candidate "$work/Attempt.thy"` and the same prover, AFP and cache arguments. Record the candidate digest, the accepted consumer, and the dependency report. A reference replay alone gives no evidence of independent authorship.

## Reviewer assignment

Start with the hand-in and an independent copy of the consumer and sampling model. Reconstruct the two experiments and compare the quantified inputs, the query count, the two projective events and the denominator. Run the candidate with `--negative` and require both outcomes. For the rejected model, take a two-element input domain, let $s=0$, $H(1)=1$, and $c=0$. The constant replacement changes the value at 1 outside the declared hidden set. Keep separate the trace-preserving assumption, Isabelle/HOL and the reported proof oracles, and any scheme-specific bound on finding.
