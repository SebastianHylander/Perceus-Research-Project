#import "@preview/curryst:0.6.0": rule, prooftree, rule-set


#show math.tack: math.scripts

#let pt(..args) = prooftree(rule(..args))

#let rvar = pt(
  name: [$["RVAR"]$],
  [$S tack x | R ~> x | R$]
)


#let svar = pt(
  name: [$["SVAR"]$],
  [$Delta | x tack_s x ~> x$]
)

#let svar-dup = pt(
  name: [$["SVAR-DUP"]$],
  [$x in Delta$],
  [$Delta | emptyset tack_s x ~> bold("dup") x; x$]
)

#let scon = pt(
  name: [$["SCON"]$],
  [$overline(y) = overline(x) - Gamma quad
    " (multiset difference)"$],
  [$Delta | Gamma tack_s C overline(x) ~>
    bold("dup") overline(y); C overline(x)$]
)


#let slam = pt(
  name: [$["SLAM"]$],
  [$x in upright("fv")(e)$],
  [$overline(y) = upright("fv")(lambda x . e)$],
  [$Delta_1 = overline(y) - Gamma$],
  [$emptyset | overline(y), x tack_s e ~> e'$],
  [$Delta | Gamma tack_s lambda x . e ~> bold("dup") Delta_1; lambda^(overline(y)) x . e'$]
)

#let slam-d = pt(
  name: [$["SLAM-D"]$],
  [$x ∉ upright("fv")(e)$],
  [$overline(y) = upright("fv")(lambda x . e)$],
  [$Delta_1 = overline(y) - Gamma$],
  [$emptyset | overline(y) tack_s e ~> e'$],
  [$Delta | Gamma tack_s lambda x . e ~> bold("dup") Delta_1; lambda^(overline(y)) x . (bold("drop") x; e')$]
)


// Application

#let sapp = pt(
  name: [$["SAPP"]$],
  [$Delta, x | Gamma tack_s e ~> e'$],
  [$Delta | Gamma, x tack_s e x ~> e' x$]
)

#let sapp-dup = pt(
  name: [$["SAPP-DUP"]$],
  [$x in Delta$],
  [$Delta | Gamma tack_s e ~> e'$],
  [$Delta | Gamma tack_s e x ~> bold("dup") x; e' x$]
)


// Let expressions

#let slet = pt(
  name: [$["SLET"]$],
  [$x in upright("fv")(e_2)$],
  [$Gamma_2 = Gamma ∩ upright("fv")(e_2)$],
  [$Delta, Gamma_2 | Gamma - Gamma_2 tack_s e_1 ~> e'_1$],
  [$Delta | Gamma_2, x tack_s e_2 ~> e'_2$],
  [$Delta | Gamma tack_s "let" x = e_1 "in" e_2 ~> "let" x = e'_1 "in" e'_2$]
)

#let slet-d = pt(
  name: [$["SLET-D"]$],
  [$x ∉ upright("fv")(e_2)$],
  [$Gamma_2 = Gamma ∩ upright("fv")(e_2)$],
  [$Delta, Gamma_2 | Gamma - Gamma_2 tack_s e_1 ~> e'_1$],
  [$Delta | Gamma_2 tack_s e_2 ~> e'_2$],
  [$Delta | Gamma tack_s "let" x = e_1 "in" e_2 ~> "let" x = e'_1 "in" bold("drop") x; e'_2$]
)


// Match

#let smatch = pt(
  name: [$["SMATCH"]$],
  [$p_i = C_i overline(z)_i$],
  [$Gamma_i = (Gamma, overline(z)_i) ∩ upright("fv")(e_i)$],
  [$Gamma'_i = (Gamma, overline(z)_i) - Gamma_i$],
  [$Delta | Gamma_i tack_s e_i ~> e'_i$],
  [$Delta | Gamma tack_s "match" x {p_i ↦ e_i} ~> "match" x {p_i ↦ bold("dup") overline(z)_i; bold("drop") Gamma'_i; e'_i}$]
)

#align(center, rule-set(svar, svar-dup, scon,slam, slam-d, sapp, sapp-dup, slet,
slet-d,
smatch))