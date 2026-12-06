#import "@preview/curryst:0.6.0": rule, prooftree, rule-set

#let VDash = symbol("\u{22A9}")

#let pt(..args) = prooftree(rule(..args))

#let rmatch_old = pt(
  name: [$["RMATCH"]$],
  [$S, x:n | R VDash e_i ~> e'_i$],
  [$p_i = C x_1 ... x_n$],
  [$S | R VDash "match" x {overline(p_i |-> e_i)} ~> "match" x {overline(p_i |-> e'_i)}$]
)

#let rmatch_new = pt(
  name: [$["RMATCH"]$],
  [$S, x: n VDash e_i | R ~> e'_i | R'_i$],
  [$p_i = C x_1 "..." x_n$],
  [$R' = inter.big R'_i$],
  [$overline(r_i) = R'_i \\ R'$],
  [$S VDash "match" x {overline(p_i |-> e_i)} | R ~> "match" x {overline(p_i |-> "drop" overline(r_i) \; e'_i)} | R'$]
)

#align(center, rule-set(rmatch_old, rmatch_new))

