#import "@preview/curryst:0.6.0": rule, prooftree, rule-set

#let VDash = symbol("\u{22A9}")

#let pt(..args) = prooftree(rule(..args))

#let rvar = pt(
  name: [$["RVAR"]$],
  [$S VDash x | R ~> x | R$]
)


#let svar = pt(
  name: [$["SVAR"]$],
  [$Delta | x VDash_s x ~> x$]
)

#let svar-dup = pt(
  name: [$["SVAR-DUP"]$],
  [$x in Delta$],
  [$Delta | emptyset VDash_s x ~> bold("dup") x; x$]
)

#let scon = pt(
  name: [$["SCON"]$],
  [$overline(y) = overline(x) - Gamma quad
    " (multiset difference)"$],
  [$Delta | Gamma VDash_s C overline(x) ~>
    bold("dup") overline(y); C overline(x)$]
)


#let slam = pt(
  name: [$["slam"]$],
  [$x in upright("fv")(e)$],
  [$overline(y) = upright("fv")(lambda x . e)$],
  [$Delta_1 = overline(y) - Gamma$],
  [$emptyset | overline(y), x VDash_s e ~> e'$],
  [$Delta | Gamma VDash_s lambda x . e ~> bold("dup") Delta_1; lambda^(overline(y)) x . e'$]
)

#let slam-d = pt(
  name: [$["slam-d"]$],
  [$x ∉ upright("fv")(e)$],
  [$overline(y) = upright("fv")(lambda x . e)$],
  [$Delta_1 = overline(y) - Gamma$],
  [$emptyset | overline(y) VDash_s e ~> e'$],
  [$Delta | Gamma VDash_s lambda x . e ~> bold("dup") Delta_1; lambda^(overline(y)) x . (upright("drop") x; e')$]
)


// Application

#let sapp = pt(
  name: [$["sapp"]$],
  [$Delta, x | Gamma VDash_s e ~> e'$],
  [$Delta | Gamma, x VDash_s e x ~> e' x$]
)

#let sapp-dup = pt(
  name: [$["sapp-dup"]$],
  [$x in Delta$],
  [$Delta | Gamma VDash_s e ~> e'$],
  [$Delta | Gamma VDash_s e x ~> bold("dup") x; e' x$]
)


// Let expressions

#let slet = pt(
  name: [$["slet"]$],
  [$x in upright("fv")(e_2)$],
  [$Gamma_2 = Gamma ∩ upright("fv")(e_2)$],
  [$Delta, Gamma_2 | Gamma - Gamma_2 VDash_s e_1 ~> e_1'$],
  [$Delta | Gamma_2, x VDash_s e_2 ~> e_2'$],
  [$Delta | Gamma VDash_s "let" x = e_1 "in" e_2 ~> "let" x = e_1' "in" e_2'$]
)

#let slet-d = pt(
  name: [$["slet-d"]$],
  [$x ∉ upright("fv")(e_2)$],
  [$Gamma_2 = Gamma ∩ upright("fv")(e_2)$],
  [$Delta, Gamma_2 | Gamma - Gamma_2 VDash_s e_1 ~> e_1'$],
  [$Delta | Gamma_2 VDash_s e_2 ~> e_2'$],
  [$Delta | Gamma VDash_s "let" x = e_1 "in" e_2 ~> "let" x = e_1' "in" upright("drop") x; e_2'$]
)


// Match

#let smatch = pt(
  name: [$["smatch"]$],
  [$p_i = C_i overline(z)_i$],
  [$Gamma_i = (Gamma, overline(z)_i) ∩ upright("fv")(e_i)$],
  [$Gamma_i' = (Gamma, overline(z)_i) - Gamma_i$],
  [$Delta | Gamma_i VDash_s e_i ~> e_i'$],
  [$Delta | Gamma VDash_s "match" x {p_i ↦ e_i} ~> "match" x {p_i ↦ bold("dup") overline(z)_i; upright("drop") Gamma_i'; e_i'}$]
)

#align(center, rule-set(svar, svar-dup, scon,slam, slam-d, sapp, sapp-dup, slet,
slet-d,
smatch))