#set align(left)

#let branches = $\{ thin overline(p_i -> e_i) thin \}$
#let ctx = $sans(upright(E))$

#let productions(..cells) = grid(
  columns: (auto, auto, auto),
  align: (left, center, left),
  column-gutter: 0.4em,
  row-gutter: 0.3em,
  ..cells,
)

#stack(
  dir: ttb,
  spacing: 0.7em,
  grid(
    columns: (13em, auto),
    column-gutter: 1.5em,
    productions(
      $e$, $"::="$, $v$,
      [],  $|$,     $e thin e$,
      [],  $|$,     $"let" space x = e space "in" space e$,
      [],  $|$,     $"match" space e thin branches$,
    ),
    productions(
      $v$, $"::="$, $x$,
      [],  $|$,     $lambda x. thin e$,
      [],  $|$,     $C thin overline(v)$,
      $p$, $"::="$, $C thin overline(x)$,
    ),
  ),
)
