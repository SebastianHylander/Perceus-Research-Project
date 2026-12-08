#set align(left)
#let marked(body) = box(fill: luma(87%), body)
#let annotation = marked($script(overline(z))$)

#let productions(..cells) = grid(
  columns: (auto, auto, auto),
  align: (left, center, left),
  column-gutter: 0.4em,
  row-gutter: 0.4em,
  ..cells,
)

#stack(
  dir: ttb,
  spacing: 0.9em,
  grid(
    columns: (auto, auto),
    column-gutter: 2.8em,
    align: left + top,
    productions(
      $e$, $"::="$, $v$,
      [],  $|$,     $e thin x$,
      [],  $|$,     $"let" space x = e space "in" space e$,
      [],  $|$,     $"match" space x thin \{ thin overline(p_i -> e_i) thin \}$,
      [],  $|$,     $#marked($"dup" thin x;$) thin e$,
      [],  $|$,     $#marked($"drop" thin x;$) thin e$,
      [],  $|$,     $#marked($r <- "dropru" thin x;$) thin e$,
    ),
    stack(
      dir: ttb,
      spacing: 0.9em,
      productions(
        $v$, $"::="$, $x$,
        [],  $|$,     $lambda_annotation x. thin e$,
        [],  $|$,     $C thin overline(x)$,
      ),
      productions($p$, $"::="$, $C thin overline(x)$),
      $Delta, Gamma space "::=" space emptyset space | space Delta union x$,
    ),
  ),
  $lambda x. thin e ≐ lambda_(overline(z)) x. thin e quad (overline(z) = upright("fv")(e))$,
)
