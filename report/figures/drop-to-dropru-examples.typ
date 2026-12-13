#show raw.line: set text(size: 8.5pt)

#grid(
  columns: (1.06fr, 1fr, 0.94fr),
  column-gutter: 7pt,
  row-gutter: 4pt,
  align: left + top,
  [*Size not known*], [*Incompatible size*], [*Reuse `x`*],
  ```ml
let x = 
  Cons(x1, x2) 
in 
  drop x;
  ...
  Cons(y1, y2)
  ```,
  ```ml
match x with
| Cons x1 x2 ->
    ...
    drop x;
    ...
    Cons(y1, y2, y3)
  ```,
  ```ml
match x with
| Cons x1 x2 ->
    ...
    ru1 <- dropru x;
    ...
    Cons@ru1(y1, y2)
  ```,
)
