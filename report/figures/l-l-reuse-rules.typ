#import "@preview/curryst:0.6.0": rule, prooftree, rule-set

#let VDash = symbol("\u{22A9}")

#let pt(..args) = prooftree(rule(..args))


#let rvar = pt(
  name: [$["rvar"]$],
  [$S | emptyset VDash x ~> x$]
)

#let rdropr = pt(
  name: [$["rdropr"]$],
  [$S|R VDash e ~> e'$],
  [$S|R, r : n VDash e ~> "drop" r; e'$]
)


#let rcon = pt(
  name: [$["rcon"]$],
  [$S | emptyset VDash C overline(x) ~> C overline(x)$]
)

#let rdrop_reuse = pt(
  name: [$["rdrop-reuse"]$],
  [$x : n in S$],
  [$S | R, r : n VDash e ~> e'$],
  [$"fresh" r$],
  [$S | R VDash "drop" x ; e ~> r <- "dropru" x; e'$]
)

#let rapp = pt(
  name: [$["rapp"]$],
  [$S | R VDash e ~> e'$],
  [$S | R VDash e x ~> e' x$]
)

#let rlet = pt(
  name: [$["rlet"]$],
  [$S | R_1 VDash e_1 ~> e'_1$],
  [$S | R_2 VDash e_2 ~> e'_2$],
  [$S | R_1,R_2 VDash "let" x = e_1 "in" e_2 ~> "let" x = e'_1 "in" e'_2$]
)

#let rlam = pt(
  name: [$["rlam"]$],
  [$emptyset | emptyset VDash e ~> e'$],
  [$S | emptyset VDash lambda_Gamma x.e ~> lambda_Gamma x.e'$]
)

#let rdrop_ru = pt(
  name: [$["rdropru"]$],
  [$S | R,r VDash e ~> e'$],
  [$S | R VDash r <- "dropru" x; e ~> r <- "dropru" x; e'$]
)

#let rdup = pt(
  name: [$["rdup"]$],
  [$S | R VDash e ~> e'$],
  [$S | R VDash "dup" x; e ~> "dup" x; e'$]
)

/*
#let rdropr = pt(
  name: [$["RDROPR"]$],
  [$S VDash e | R, r : n ~> e' | R', r : n$],
  [$S VDash e | R, r : n ~> "drop" r;e' | R'$]
)
*/

#let rdrop = pt(
  name: [$["rdrop"]$],
  [$S | R VDash e ~> e'$],
  [$S | R VDash "drop" x ; e ~> "drop" x ; e'$]
)


#let rmatch = pt(
  name: [$["rmatch"]$],
  [$S, x:n | R VDash e_i ~> e'_i$],
  [$p_i = C x_1 ... x_n$],
  [$S | R VDash "match" x {overline(p_i |-> e_i)} ~> "match" x {overline(p_i |-> e'_i)}$]
)

#align(center, rule-set(rvar, rdropr, rcon, rdrop_reuse, rapp, rlet, rlam, rdrop_ru, rdup, rdrop, rmatch))

