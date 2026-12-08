#set align(left)
#set text(size: 10.5pt)

#let heap = $sans(upright(H))$
#let ctx = $sans(upright(E))$
#let sep = math.class("relation", sym.bar.v)
#let bind = math.scripts(sym.arrow.r.bar)
#let subst = math.class("normal", sym.colon.eq)
#let step = $scripts(arrow.r.long)_r$
#let branches = $\{ thin overline(p_i -> e_i) thin \}$
#let args = $x_1 thin dots.h thin x_n$
#let closure = $lambda_(overline(z)) x. thin e$
#let captured = $lambda_(overline(x)) y. thin e'$
#let dropru = $r <- "dropru" space x; thin e$

// Each group aligns rule names, initial configurations, arrows, and results.
#let rules(..cells) = grid(
  columns: (auto, auto, auto, auto),
  column-gutter: 0.6em,
  row-gutter: 0.42em,
  align: left + horizon,
  ..cells,
)

#stack(
  dir: ttb,
  spacing: 0.9em,
  grid(
    columns: (1fr, auto),
    column-gutter: 2em,
    align: left + horizon,
    stack(dir: ttb, spacing: 0.25em,
      $heap : x bind (NN^+, v)$,
      $ctx "::=" square.stroked sep ctx thin x sep "let" space x = ctx space "in" space e$,
    ),
    $display(frac(
      heap sep e step heap' sep e',
      heap sep ctx[e] scripts(arrow.r.long.bar)_r heap' sep ctx[e'],
    )) quad [#text(size: 0.85em)[EVAL]]$,
  ),
  rules(
    $(italic("lam")_r)$, $heap sep closure$, step,
      $heap, f bind^1 closure sep f quad "fresh" space f$,
    $(italic("con")_r)$, $heap sep C thin args$, step,
      $heap, z bind^1 C thin args sep z quad "fresh" space z$,
    $(italic("app")_r)$, $heap sep f thin y$, step,
      $heap sep "dup" space overline(z); thin "drop" space f; thin e[x subst y] quad (f bind^n closure) in heap$,
    $(italic("match")_r)$, $heap sep "match" space y thin branches$, step,
      $heap sep e_i [overline(x) subst overline(z)] quad "with" space p_i = C thin overline(x)
        space "and" space (y bind^n C thin overline(z)) in heap$,
    $(italic("let")_r)$, $heap sep "let" space x = z space "in" space e$, step,
      $heap sep e[x subst z]$,
  ),
  rules(
    $(italic("dup")_r)$, $heap, x bind^n v sep "dup" space x; thin e$, step,
      $heap, x bind^(n+1) v sep e$,
    $(italic("drop")_r)$, $heap, x bind^(n+1) v sep "drop" space x; thin e$, step,
      $heap, x bind^n v sep e quad "if" space n >= 1$,
    $(italic("dlam")_r)$, $heap, x bind^1 captured sep "drop" space x; thin e$, step,
      $heap sep "drop" space overline(x); thin e$,
    $(italic("dcon")_r)$, $heap, x bind^1 C thin overline(x) sep "drop" space x; thin e$, step,
      $heap sep "drop" space overline(x); thin e$,
  ),
  stack(dir: ttb, spacing: 0.45em,
    [Extension with reuse (with fresh $z, overline(z)$)],
    rules(
      $(italic("drop")_(italic("ru")))$, $heap, x bind^(n+1) v sep dropru$, step,
        $heap, x bind^n v, z bind^1 () sep e[r subst z] quad "if" space n >= 1$,
      $(italic("dlam")_(italic("ru")))$, $heap, x bind^1 captured sep dropru$, step,
        $heap, z bind^1 () sep "drop" space overline(x); thin e[r subst z]$,
      $(italic("dcon")_(italic("ru")))$, $heap, x bind^1 C thin overline(x) sep dropru$, step,
        $heap, overline(z) bind^1 (), z bind^1 C thin overline(z) sep "drop" space overline(x); thin e[r subst z]$,
    ),
  ),
)
