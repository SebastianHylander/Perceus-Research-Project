#show raw.line: set text(size: 8.5pt)

#grid(
  columns: (1.06fr, 1fr, 0.94fr),
  column-gutter: 7pt,
  row-gutter: 4pt,
  align: left + top,
  [*Fresh identifiers*], [*Original names*], [*Shortened notation*],
  ```fs
  topfun var0 =
    fun var1 -> fun var2 ->
      let var13 = var1 in
      match var13 with
      | Cons var3 var4 ->
        let var11 =
          let var5 = var2 in
          let var6 = var3 in
          var5 var6
        in ...
  ```,
  ```fs
  topfun map =
    fun xs -> fun f ->
      let var13 = xs in
      match var13 with
      | Cons x xx ->
        let var11 =
          let var5 = f in
          let var6 = x in
          var5 var6
        in ...
  ```,
  ```fs
  topfun map =
    fun xs -> fun f ->
      match xs with
      | Cons x xx ->
        let var6 = f x in
        ...
  ```,
)
