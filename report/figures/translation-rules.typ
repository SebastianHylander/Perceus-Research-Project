// Include with #include "translation-rules.typ".
#figure(
  kind: image,
  {
    set align(left)
    set grid(
      columns: (auto, auto),
      align: left + horizon,
      column-gutter: 0.12em,
      row-gutter: 0.42em,
    )
    stack(
      dir: ttb,
      spacing: 0.66em,
      grid(
        $⌊x⌋$,                      $= space x$,
        $⌊λ x. thin e⌋$,            $= space λ x. thin ⌊e⌋$,
        $⌊e thin e'⌋$,              $= space "let" space f = ⌊e⌋ space "in" space "let" space x = ⌊e'⌋ space "in" space f thin x$,
        $⌊C thin v_1 … v_n⌋$,       $= space "let" space x_1 = ⌊v_1⌋ space "in" … "let" space x_n = ⌊v_n⌋ space "in" space C thin x_1 … x_n$,
      ),
      grid(
        $⌊"match" space e thin \{ thin overline(p_i → e_i) thin \}⌋$,
        $= space "let" space x = ⌊e⌋ space "in" space "match" space x thin \{ thin overline(p_i → ⌊e_i⌋) thin \}$,
        $⌊"let" space x = e_1 space "in" space e_2⌋$,
        $= space "let" space x = ⌊e_1⌋ space "in" space ⌊e_2⌋$,
      ),
    )
  },
)
