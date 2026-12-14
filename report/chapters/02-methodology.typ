// `flex-caption` gives a figure a long caption (shown beneath it) and a short
// title (shown in the List of Figures / Tables). Import it in every chapter
// that has figures — chapters are `#include`d and do not inherit main.typ's
// imports.
//= Methodology
#show math.tack: math.scripts


= Language
We base the syntax of our source language on $lambda^1$, the linear resource calculus that #cite(<perceus>, form: "prose") introduced to describe Perceus. A program is a single expression. @fig:source-language denotes the grammar for expressions $e$, values $v$, and patterns $p$. An overline denotes a sequence. For example, $C thin overline(v)$ is a constructor with a sequence of field values, and $C thin overline(x)$ is a pattern that names those fields.

#figure(
  kind: image,
  rect[#include "../figures/source-language.typ"],
  caption: [Syntax of $lambda^1$, from Figure 2 of #cite(<frame_limited_reuse>, form: "prose").],
) <fig:source-language>

In an application $e_1 thin e_2$, the first expression denotes the function and the second its argument. A lambda $lambda x. thin e$ binds its parameter $x$ in the body $e$. A $"let" space x = e_1 space "in" space e_2$ expression introduces a name $x$ for $e_1$ that can be used in $e_2$. Variables are lexically scoped. For example, in $"let" space x = A space "in" space ("let" space x = B space "in" space x)$, the final $x$ refers to the inner binding.

We represent the source language in F\# with the type `Expr`. Both `Id` and `C` are type synonyms for `string`. An `Id` names a variable and a `C` names a data constructor.
#figure(
  kind: image,
  caption : [Implementation of $lambda^1$ in F\#],
  align(left)[
  ```fs
  type Pattern = C * Id list

  type Expr =
    | Var of Id
    | Lam of Id * Expr
    | App of Expr * Expr
    | Let of Id * Expr * Expr
    | Match of Expr * (Pattern * Expr) list
    | Con of C * Expr list
  ``` 
  ]
)<fig:impl_expr>


A data constructor has a name and an ordered list of fields. For example, ```fs Con ("Nil", [])``` represents an empty list. The grammar writes a constructed value as $C thin overline(v)$. Our `Con` accepts an expression for each field. A `Match` consists of an input expression and a list of branches. Each branch pairs a pattern with a body. The pattern introduces one variable per field, in order, and these variables are local to the branch body. Since `Nil` has no fields, its pattern introduces no bindings.

== Top-level functions
Since $lambda^1$ does not allow recursion, which is an essential part of functional programming, we have introduced top-level functions in our implementation. Lorenzen & Leijen gets around this by making their implementation in the Koka language, where recursion is inherently allowed. Top-level functions are defined at the start of a project and all top-level functions can be defined recursively, and mutually recursively with other top-level functions. 
#figure(
  kind: image,
  caption : [Implementation of `ITopExpr`],
  align(left)[
    ```fs
    type ITopExpr =
    | IFun of IId * IExpr * ITopExpr
    | ICont of IExpr
    ```]
)
An expression now starts as an `ITopExpr` ensuring that all top-level functions are defined at the start, and once a continuation `Cont` is reached only normal expressions adhering to $lambda^1$ occurs. Top-level functions will not be reference counted, as they will be globally available and should never be duplicated, dropped or reused. 
As a result of not reference counting top-level functions, a variable referencing a top-level function is treated differently than other variables, and will not be considered in any expression as a free variable.

 For the remainder of the paper when discussing Perceus and drop-guided reuse, implementations and specifics regarding top-level functions will be mostly left out. 

== Example
We will write examples in an F\# inspired syntax, but all examples can be parsed into an `Expr` type given in @fig:impl_expr. A simple identity function :
```fs let id = fun x -> x in id end``` will be parsed as the `Expr` ```fs Let ("id", Lam ("x", Var "x"), Var "id")```. Similarly to Lorenzen & Leijen(p.3), we will use a map function to show an example of drop-guided reuse.

#figure(
  kind: image,
  caption : [Running example of an implementation of a map function],
  align(left)[
    ```ml
    topfun map = fun xs -> fun f ->
        match(xs) {
            Cons(x,xx) {
                Cons (f x, map xx f)
            }
            Nil() -> Nil()
        }
    ; map
    ```
  ]
)<fig:map_example>
There is no type system in our language, but this function takes a list `xs` and a function `f` as arguments. As an `Expr` this is a `Con` and a `Lam`.  It then matches `xs` to see if there are elements left in the list, if so it applies `f` to the first element, and recursively calls `xx` with the same function.

We will use `map` throughout the paper to illustrate how Perceus and reuse-analysis transforms an expression. 

= Normalization <sec:normalization>
#cite(<frame_limited_reuse>, form: "prose") denote the normalized form of $lambda^1$ by $lambda^(1n)$. We translate each source expression into this syntax before inserting reference-counting operations. Normalization makes the source language's evaluation order explicit by introducing $"let"$ bindings for intermediate results. We write $floor.l e floor.r$ for the normalized form of $e$ and use the translation rules from Figure 3 of their paper.
After normalization, function arguments, constructor fields, and the input to a $"match"$ are all variables. If one of these positions originally contains a compound expression, a $"let"$ binding gives its result a name. The reference-counting analysis can then track uses of that result through its variable.
#figure(
  rect[#include "../figures/translation-rules.typ"],
  caption: [Translation from $lambda^1$ to $lambda^(1n)$ from Figure 3 of Lorenzen & Leijen. ]
)<fig:normalization>

== Implementation
We implement the translation from $e$ to $floor.l e floor.r$ following the normalization rules from @fig:normalization. Each binding receives a fresh integer identifier so that later analyses can distinguish bindings with the same source name. The reference-counting and reuse passes later introduce $"dup"$, $"drop"$, and $"dropru"$ which are marked with grey as they are not exposed to users of the language, as seen in @fig:normalized-syntax.

#figure(
  kind: image,
  rect[#include "../figures/normalized-syntax.typ"],
  caption: [The normalized linear resource calculus $lambda^(1n)$, from Figure 4 of #cite(<frame_limited_reuse>, form: "prose").],
) <fig:normalized-syntax>

The last line of @fig:normalized-syntax defines the lambda annotation with $overline(z) = upright("fv")(e)$, where $"fv"(e)$ are the free variables of $e$ (excl. top-level functions). This is later used by Perceus to insert dups and drops of variables.

In our implementation a let-binding, $"let" x = e_1 "in" e_2$, also records the free variables of $e_2$ in the normalization. Similarly to lambda-expression this is used later by Perceus.

When normalized, a source expression of type `Expr` is returned as an `IExpr`. `IExpr` is our representation of the normalized syntax from @fig:normalized-syntax.

In our definition of `IExpr`, the final field of `ILam` stores the free variables of the function body, and the final field of `ILet` stores the free variables of `e2`. Now `IId` is a type synonym for `int` while `IC` remains a type synonym for `string`.

#figure(
  kind: image,
  caption : [Implementation of $lambda^(1n)$ in F\#],
  align(left)[
    ```fs
    type IExpr =
      | IVar of IId
      | ILam of IId * IExpr * IId Set
      | IApp of IExpr * IId
      | ILet of IId * IExpr * IExpr * IId Set
      | IMatch of IId * (IPattern * IExpr) list
      | ICon of IC * IId list * IId Option
      | Dup of IId * IExpr
      | Drop of IId * IExpr
      | DropRu of IId * IId * IExpr
    ```
  ]
)
== Result of normalization
@fig:map-normalization shows the same example of `map` in three forms. The left panel shows the direct output of normalizing the `map` function from @fig:map_example. To ensure that new variables are fresh, we alpha-rename all existing variables while doing normalization. For pretty printing code for this report we can restore the original names, as seen in the middle panel, but our implementation uses the alpha-renamed variables. 

#figure(
  kind: image,
  include "../figures/map-normalization.typ",
  caption: [Three views of beginning of the normalized `Cons` branch of `map`.],
) <fig:map-normalization>

From the examples in Lorenzen & Leijen's paper, and the purpose of the normalization, we gathered that when the normalization wraps a variable in a new let-binding, this binding is redundant as it simply renames the variable. We have decided to ignore such redundant bindings in the examples throughout the paper for simplicity, as seen on the right panel of @fig:map-normalization. However to ensure that our implementation fully matches the normalization, our code uses the explicit normalization described in @fig:normalization, and this simplification is only for the purpose of examples.


= Reference Counting w. Perceus <sec:perceus>
After an expression has been normalized the next step is to insert the reference counting operations $"dup"$ and $"drop"$. Reinking et al. introduced the Perceus algorithm to do this. By keeping track of variable ownership, the algorithm can drop a variable as soon as it is no longer used. Given a _cycle-free_ program, meaning a program where no heap object ever refers back to itself either directly or through a chain of other objects, the resulting output of Perceus is garbage-free, where only live references are retained.

The Percus paper introduced the linear resource calculus for $lambda^1$ to formalize this. They use two environments: the borrowed environment $Delta$ and a linear environment $Gamma$ of owned variables, with which they defined syntax-directed rules that specified the Perceus algorithm.  

With the extra normalization step, Lorenzen & Leijen were able to simplify the Perceus algorithm and defined new derivation rules for $lambda^(1n)$. Specifically, they only split the owned environment $Gamma$ in the $"LET"$ rule, and not in the $"APP"$ and $"CON"$ rules, which made reference-counting simpler. 

Lorenzen & Leijen only published logical derivation rules for $lambda^(1n)$ that where ambiguous in the derivation instead of the syntax-directed set of rules from the first paper. We decided to rewrite the rules for $lambda^(1n)$ as a syntax-directed set of rules inspired by the ones by Reinking et al.

#figure(
  rect[#include "../figures/perceus-rules.typ"],
  caption: [Syntax-directed rules for $lambda^(1n)$]
)<fig:syntax-directed-perceus>
This syntax directed set of rules uphold the four invariants for every judgement $Delta | Gamma tack _s e ~> e'$:
+ $Delta inter Gamma = emptyset$
+ $"fv"(e) subset.eq Delta union Gamma$
+ $Gamma subset.eq "fv"(e)$
+ Every variable has multiplicity at most one in $Delta$ and in $Gamma$
These invariants are the same as in fig 8. of @perceus.  

Recall that since top-level functions are not part of the Perceus analysis, and variable referencing a top-level function is not considered a free variable, top-level functions used by an expression $e$ are not part of $"fv"(e)$.

== Implementation
Since the rules in @fig:syntax-directed-perceus are syntax-directed, we were able to apply each rule directly in our implementation and annotate them with their formal specification.  
We implement Perceus as a recursive function taking an `IExpr` and a `Context`, and returning the modified `IExpr`. A `Context` is a type containing a set of borrowed variables, a set of owned variables and a set of top-level variables, all of type `IId Set`. 

As a simple example we can see the implementation of the $"SAPP-DUP"$ rule:
#figure(
  kind: image,
  caption : [Implementation of the Perceus algorithm example],
  align(left)[
    ```fs
    let rec _perceus (e : IExpr) (ctx : Context) : IExpr = 
        match e with
        ...
        | IApp(e, x) when is_borrowed x ctx -> // SAPP-DUP
            let e' = perceus e ctx
            Dup(x, IApp(e', x)) 
    ```
  ]
)
The condition $x in Delta$ is a when-clause using the helper function `is_borrowed` to check that x is in the borrowed context, and the evaluation $Delta | Gamma tack_s e ~> e'$ happens with a recursive call. To add a `Dup` we simply wrap the `IApp` in a `Dup` and we return this as the final result. To keep the implementation simple, if no case match, the function simply throws an error indicating that the derivation is not possible.

== Result of running Perceus
Running our implementation of Perceus on the normalized `map` example from @fig:map-normalization, we can see the added dup and drop operations:  
#figure(
  kind: image,
  caption : [The map function after running the Perceus algorithm],
  align(left)[
  ```ml
topfun map = 
  fun xs ->
    fun f ->
      match xs with
      | Cons x xx ->
        dup xx; dup x; drop xs; let var6 = (dup f; f) x in
        let var7 =
          let var5 = map xx in
          var5 f
        in
        Cons(var6, var7)
      | Nil -> drop f; drop xs; Nil
  ; map
  ``` ]
)<fig:example_perceus>
The first change is that two dups and a drop operation are added at the start of the first match case. This is the $"SMATCH"$ rule that always dups elements of the matching case, then because `xs` is not used in the case it is dropped. 
On the same line a dup of `f` is also added. This is added because `f` is both applied to x, and passed in the recursive call.
The Nil case simply drops `f`, `xs` and `map` following $"SMATCH"$, because none of them are used. 
Our result matches the output that Lorenzen & Leijen (p. 4) got after running Perceus. 



= Reuse analysis using drop-guided reuse
With the $"dup"$ and $"drop"$ operations added by the Perceus algorithm, as described in @sec:perceus, it is now possible to introduce the drop-guided reuse also introduced by Lorenzen & Leijen. @frame_limited_reuse Drop-guided reuse essentially works by deciding at any given $"drop"$, to either leave it as a $"drop"$ or make it into a $"dropru"$ making a reuse token of the dropped variable, which can be used later when making a data-constructor. 

== Original algorithm
Lorenzen & Leijen made a set of rules (@fig:ll-reuse) to describe the their algorithm. This algorithm makes use of two sets $S, R$. $S$ maps variables to their heap size, if it is known, while $R$ maps reuse tokens to their available heap size.
#figure(
  rect[#include "../figures/l-l-reuse-rules.typ"],
  caption: [Lorenzen & Leijen's rules for drop-guided reuse, as seen in fig. 7 of @frame_limited_reuse]
)<fig:ll-reuse>

This algorithm heavily relies on the rule $"rdropr"$ which essentially drops a reuse variable if the expression can be evaluated without the reuse variable present. This is ambiguous as the placements of these drops can be anywhere in the evaluation as long as all reuse variables are dropped before a leaf. 

 They later discussed some of the choices they had made when implementing the algorithm, how they handle reuse on runtime, the splitting of $R$ in $"rlet"$ and more. 





/*
In our rules we decided to change how $R$ is used and handled. Instead of forcing $R$ to be $emptyset$ in the $"RVAR", "RCON"$ and $"RLAM"$, these rules, as well as the others, will return a new $R'$ consisting of the reuse variables that where not used in the evaluation. To do this we also moved $R$ from being part of the premise of the rules to be an explicit part of the output of the derivation. 
Furthermore Lorenzen & Leijen mentioned that their implementation depended on the runtime evaluation to recognize $"drop r; C" overline("x")$ as a reuse opportunity. We have decided to assign a reuse token to a constructor if there exists a reuse variable mapping to a fitting heap size, as seen in $"RCON-REUSE"$. 

To make sure that these rules are still frame limited we maintain the following invariance that for all judgements $S \u{22A9} e | R ~> e' | R'$ we have $R' subset.eq R$. This ensures that a reuse variable can never be propagated further back than its origin. This is especially important in $"RMATCH"$ as it allows us to drop all the necessary unused reuse variables immediately when entering a given branch, as well as $"RLET"$ as it allows us to pass $R'$ directly into the next evaluation of $e_2$ since $R'$ only consists of reuse variables that was already part of $R$ and have not been used by $e_1$. 
*/

// Alternate structure for describing out rules
== Rewriting drop-guided reuse

Similar to what we did for the Perceus algorithm we took these rules as well as their comments for implementation and defined a deterministic set of rules derived from theirs, which reflects more directly the choices we made for the implementation.

#figure(
  rect[#include "../figures/reuse-rules.typ"],
  caption: [Deterministic derivation rules for drop-guided reuse],
)<fig:reuse-rules>

The most important difference is the way $R$ is handled. In Lorenzen & Leijen's paper they mention that ideally a $"drop"$ should only be made into a $"dropru"$ if there is an actual opportunity for reuse to occur. In their implementation they handle this by statefully passing all possible reuse tokens, checking if they are used and only keeping the ones that were consumed. To be more explicit with this check, we decided to move $R$ from the left-hand side of the judgement to the right-hand part in order to make $R$ an explicit part of the output of a given evaluation. We also changed the rules so that any unused reuse variable is returned, instead of forcing all reuse variables to be consumed. This is especially interesting in $"RVAR", "RCON"$ and $"RLAM"$ where $R$ was initially expected to be empty, whereas $R$ is simply returned with our rules.

The new representation of reuse variables allows us to explicitly make the check of whether a $"drop"$ should be made into a $"dropru"$ by simply checking if the reuse token made at the step still exists in $R'$ which consists of all the reuse variables that were never used.

To make sure that these rules are still frame limited we maintain the invariance that for all judgements $S \u{22A9} e | R ~> e' | R'$ we have $R' subset.eq R$. This ensures that a reuse variable can never be propagated further back than its origin. This is especially important in $"RMATCH"$ and $"RLET"$. In $"RMATCH"$ it allows us to drop all the unused reuse variables immediately when entering a given branch. In $"RLET"$ it allows us to pass $R'$ directly into the next evaluation of $e_2$ since $R'$ only consists of reuse variables that were already part of $R$ and have not been used by $e_1$. 

Furthermore Lorenzen & Leijen mentioned that their implementation depended on the runtime evaluation to recognize $"drop r; C" overline("x")$ as a reuse opportunity. We have decided to assign a reuse token to a constructor if there exists a reuse variable mapping to a fitting heap size, as seen in $"RCON-REUSE"$. This is to separate dropped reuse tokens from consumed reuse tokens. In Lorenzen & Leijen's implementation the runtime evaluation pattern-matches to find a potential reuse opportunity and only then verify that the heap size fits for the new variable. In our implementation we only drop reuse tokens that are not used, and assign reuse tokens explicitly to a data constructor if they are going to be used to avoid this check on runtime.

== Clarification and discussion of reuse rules
\
*From $"drop"$ to $"dropru"$* - When the derivation encounters a $"drop"$ of a variable $x$, there are three different rules that will determine whether to rewrite to a $"dropru"$: $"RDROP"_1, "RDROP"_2$ and $"RDROP-REUSE"$. If the size of the dropped variable is unknown and thus $x:n in.not S$, then $"RDROP"_1$ will not change the $"drop"$, as seen in the first example of @fig:dropru_examples, where the size of `x` is not known, because it has not been used in a `match`, and no reuse happens even though it technically has the same size as the new cons. If on the other hand the size of $x$ is known, ($x:n in S$) a fresh reuse variable $r$ is made and added to the evaluation of the continuation. 
Then depending on whether $r$ is present in the returned $R'$, either $"RDROP"_2$ or $"RDROP-REUSE"$ will be used. If $r in R'$ it means that the reuse variable was never consumed, $"RDROP"_2$ will therefore not change the $"drop"$, as seen in the second example where the size of `x` and the new cons do not match. But if $"r" in.not R'$ it means that it was consumed and there is a reuse opportunity in which case $"RDROP-REUSE"$ will transform the $"drop"$ into a $"dropru"$. This can be seen in the last example where `x` has a known size equal to the size of the new cons, meaning that a reuse token `ru1` is made by `dropru`, and assigned to the new cons.

#figure(
  kind: image,
  caption: [Examples of drop to dropru decision],
  include "../figures/drop-to-dropru-examples.typ"
)<fig:dropru_examples>

*$"RMATCH"$* - A very important rule that received quite a rework in our new ruleset is $"RMATCH"$. In the original paper any branch $e_i$ must be derived successfully with $R$. In their ruleset this happens because for every branch the unused reuse variables will simply be dropped eventually using their $"RDROPR"$ rule. Our rule does the same, but $"RMATCH"$ will explicitly insert the drops for all the unused reuse variables of a given branch. 

#figure(
  rect[#include "../figures/rmatch-figure.typ"],
  caption: [$"RMATCH"$ as seen in the original rules by Lorenzen & Leijen(Top) and the rewritten rule with explicit drops of unused reuse variables(Bottom)]
)<fig:rmatch-change>

As seen in @fig:rmatch-change the returned $R'$ consists of the intersection of all $R'_i$ meaning that $"RMATCH"$ returns the reuse variables that are not used by any branch. 
Another approach that would seem viable would be to let $R'$ be the union of all returned $R'_i$, as in the reuse variables at least one branch did not use. The problem with this approach is that now $R'$ contains reuse variables that might have been used in some branches, and we cannot simply drop these.

Taking the intersection returns the reuse variables that definitely was not consumed. 
Lastly the difference between unused reuse variables on the current branch $R'_i$ and reuse variables not used by any branch $R'$ must be the reuse variables specifically not used by the current branch. We add drops for these reuse variables at the start of a branch, to ensure that they are consumed. 

// should we talk about x:n being added to S? This is the only place we get a size of variables

*$"RLET"$* - The only expression that requires $R$ to be split and shared between two different expressions is $"RLET"$. Here we follow Lorenzen & Leijen's method of letting $e_1$ consume as many reuse variables as possible and passing the rest to $e_2$. This can easily be done since the invariance of $R$ ensures that the returned $R'$ is a subset of $R$ after evaluating $e_1$. This allows us to evaluate $e_2$ with the remaining reuse variables $R'$, since $R'$ only contains variables form the original $R$ that were not used when evaluating $e_1$.

== Implementation
Like when implementing Perceus, our rules in @fig:reuse-rules are deterministic and simple to implement in F\#. As an example of this we show the implementation of the $"RDROP"_1$, $"RDROP"_2$ and $"RDROP-REUSE"$ rules.
#figure(
  kind: image,
  caption : [Part of our implementation of reuse analysis],
  align(left)[
    ```fs
    let rec _reuse (s: Map<IId, int>) (e : IExpr) (r: Map<IId, int>)
                                            : (IExpr * Map<IId, int>) statemonad = 
        match e with
        | Drop(x, e) -> // RDROP-REUSE && RDROP1 && RDROP2
            match s.TryFind x with
            | None ->  reuse s e r >>= fun (e', r') -> //RDROP1
                ret ( Drop(x, e'), r')
            | Some n -> 
                inc_counter_monad () >>= fun r_key -> 
                reuse s e (Map.add r_key n r) >>= fun (e', r') ->
                if Map.containsKey r_key r' then // RDROP2
                    ret ( Drop(x, e'), Map.remove r_key r')
                else // RDROP-REUSE
                    ret ( DropRu(x, r_key, e'), r')
        ...
    ```
  ]
)
The function takes `s` a Map from `IId` to `int` corresponding to $S$, it takes an `IExpr` `e` which is the expression being evaluated and it takes `r` which is a Map from `IId` to `int` corresponding to $R$. When evaluating a `Drop` we first check if we know the size of `x`, which happens if `x` is in `s`. If the size is not known we recursively evaluate `e'` and keep the `Drop` as defined by $"RDROP"_1$. If on the other hand `x`'s heap size is known a fresh reuse variable `r_key` is made and `e'` is evaluated with `r_key` added to the potential reuse variables `r`. After the recursive call we check if `r_key` is in the returned `r'` keeping the `Drop` if it is defined by $"RDROP"_2$ and otherwise transforming the `Drop` to a `DropRu` if `r_key` had been consumed, defined by $"RDROP-REUSE"$. The implementation makes use of a state monad, which is keeping a global counter used for making fresh reuse variables throughout the reuse analysis. We decided not to include $R$ in this state monad in order to keep the implementation close to the rules and clearly show how $R$ is modified throughout the analysis.

== Result of running drop-guided reuse

Applying drop-guided reuse to the map example (@fig:example_perceus) gives the following output:
#figure(
  kind: image,
  caption: [The map function after running drop-guided reuse.],
  align(left)[
```ml
topfun map = 
  fun xs ->
    fun f ->
      match xs with
      | Cons x xx ->
        dup xx; dup x; ru1 <- dropru xs; let var6 = (dup f; f) x in
        let var7 =
          let var5 = map xx in
          var5 f
        in
        Cons@ru1(var6, var7)
      | Nil -> drop f; ru2 <- dropru xs; Nil@ru2
; map
```
  ]

)<fig:map-reuse>

Two reuse tokens are created, and we print these as `ru1 <- dropru x` where dropru drops `x` and creates the reuse token `ru1`. 
The first reuse can happen in the `Cons` branch. The algorithm determines the size of `xs` to be 2 by matching on a `Cons` with two values. Later a new `Cons` of size 2 is created, so `xs` may be reused. 
The reuse token `ru1` is therefore created and used when making the new `Cons`, instead of allocating new memory. 
The second reuse happens when `xs` matches a `Nil`. Because the branch returns a `Nil`, `xs` can also be reused in this case. 
`map` can now avoid making new memory cells, and simply reuse the existing ones while mapping over the list.

= Interpreter and heap semantics

Our interpreter evaluates the `IExpr` produced by Perceus and drop-guided reuse. We follow the heap semantics of #cite(<frame_limited_reuse>, form: "prose"), shown in @fig:heap-semantics. A configuration $sans(upright(H)) med | med e$ pairs the heap with the current expression. A heap entry $x scripts(↦)^n v$ denotes the value $v$ stored at $x$ with the reference count $n$. The arrow $scripts(arrow.r.long)_r$ relates a configuration to the one reached after a single evaluation step. For example, in the context $"let" space x = square.stroked space "in" space e$, the hole marks the right-hand side of the binding. The evaluation rule lets that expression take a step while the body $e$ waits.

#figure(
  kind: image,
  rect(inset: (x: 5pt, top: 7pt, bottom: 5pt))[#include "../figures/heap-semantics.typ"],
  caption: [Reference-counted heap semantics for $lambda^(1n)$, from Figure 5 of #cite(<frame_limited_reuse>, form: "prose").],
) <fig:heap-semantics>

Evaluating a lambda or constructor, $(italic("lam")_r)$ and $(italic("con")_r)$, allocates a fresh heap entry with a reference count of one. A `dup` is evaluated with $(italic("dup")_r)$ and increments the count. When we drop a reference, the current reference count determines which heap rule applies. If the count is greater than one, $(italic("drop")_r)$ decrements it and the value stays in the heap. If we are dropping the last reference, $(italic("dlam")_r)$ or $(italic("dcon")_r)$ removes the entry and introduces a `drop` for each captured reference or constructor field, respectively. Each of these drops in turn checks the count of the object it reaches.

Similarly, when evaluating a $"dropru"$ the reference count determines which rule applies. If the count is greater than one, $(italic("drop")_(r u))$ decrements it and produces a token with the unit value `()`. Dropping the last reference to a lambda expression, $(italic("dlam")_(r u))$ removes the entry and produces a token with the unit value `()` and a `drop` for each captured reference. Dropping the last reference to a `Con`, $(italic("dcon")_(r u))$ removes the entry and produces a token with one unit placeholder per field, a `drop` for each child, and a reference to the original constructor which we save as the reuse token.

The `Cons` branch of the `map` example in @fig:map-reuse illustrates how these rules work with the instructions inserted by Perceus w. reuse-analysis. Matching is evaluated with $(italic("match")_r)$ and gives the names `x` and `xx` to the head and tail of `xs`. Perceus inserts `dup xx; dup x` so the branch owns a reference to each child before `dropru xs`. If `xs` is uniquely owned `dropru xs` is evaluated with $(italic("dcon")_(r u) )$ rule that assigns the reuse token to `xs`, and drops its two field references. But since  `xx` and `x` were dupped, both children still alive for `f x` and `map xx f`.

The call `(dup f; f) x` from the code, is an example of function application and shows reference-counting operations are performed at runtime too. Perceus inserted `dup f` because `map` later needed `f` again for the recursive call. When the interpreter applies `f`, the application rule $(italic("app")_r)$ looks up the closure that `f` refers to. It duplicates each reference captured by that closure, then drops the reference to `f` that is consumed by this call. The function body thus owns its captured references, even when called multiple times and even if the call releases the last reference to the closure.

== Implementation

Our interpreter was made to follow the heap semantics of @frame_limited_reuse shown in @fig:heap-semantics as closely as possible. 
The current interpreter does not obtain the memory optimization that reuse could have provided because it models the heap with an immutable F\# `Map`. On successful reuse it creates a new `HeapEntry` for the result and stores it under the original integer key in an updated map. The old and new constructor values are separate F\# objects whose storage is managed by the .NET runtime. Because we do not utilize direct memory access, reusing a location therefore still requires the allocation cost of a fresh constructor. This is a limitation of our implementation, and we discuss this further in @sec:discussion2.
#figure(
  kind: image,
  caption : [Implementation of types used for the interpreter],
  align(left)[
    ```fs
    type Loc = int

    type Env = Map<IId, Loc>

    type Value =
        | VClosure of IId * IExpr * Env
        | VCon of IC * Loc list

    type HeapEntry = {
        rc: int
        value: Value
        reuseTarget: Loc option
        isTopLevelFunction: bool
    }

    type Heap = Map<Loc, HeapEntry>

    type State = {
        heap: Heap
        nextLoc: Loc
        top: Env // Top level functions
    }
    ```
  ]
)<fig:heap_types>

As seen in @fig:heap_types we represent a heap location (`Loc`) as a type synonym for an integer. The environment maps each normalized variable identifier (`IId`) to a location, and the heap maps each location to a `HeapEntry`. A `HeapEntry` holds an integer reference count (`rc`) a value (`VClosure` or `VCon`), an optional `ReuseTarget` and a boolean for tracking top level expressions to ensure these entries are not dropped. `ReuseTarget` is set only for reuse tokens which are stored on the heap and created by `dropru` pointing to the original constructor that was dropped.

A `State` record carries the current heap and the next fresh location (`nextLoc`) between evaluation steps. We start with an empty heap and `nextLoc` set to zero. When a rule requires a fresh location, we store the new entry at `nextLoc` and increment the counter by one. The `State` also keeps track of top-level functions.

We implement the substitutions in @fig:heap-semantics by extending the environment. For example, when `xs` matches `Cons(x, xx)` of the same length, we bind `x` and `xx` to the two fields of `xs`.

Where the heap rules introduce `dup` and `drop` steps, our interpreter performs them directly on heap locations. The `IApp` case calls `dupLoc` on each location in the closure's environment before calling `dropLoc` on the closure. The same `dropLoc` function handles the recursive drops when an entry loses its last reference.

The three reuse rules at the bottom of @fig:heap-semantics describe what happens when we evaluate `r <- dropru xs`. When evaluating a $"dropru"$, our interpreter drops a reference to `xs`. It also returns the location storing `xs` which we bind to `r`, if the last reference was dropped. 
If there are more references to `xs` it cannot be reused and the location is not returned.
When dropping a data contructor with a single reference, we drop all the children of the contructors fields once before returning the location of the contructor.

The main part of our interpreter is the `_evalc` function which evaluates an `IExpr` in a given environment and state, returning the location of the resulting heap entry and the updated state. 
When evaluating an `ICon` we look up its field locations and pass the indicated reuse token to `allocWithReuse` when the constructor has a reuse annotation.

#figure(
  kind: image,
  caption: [Implementation of the `ICon` case in our interpreter.],
  align(left)[
    ```ml
let rec _evalc (env: Env) (state: State) 
                (expr: IExpr) (cont: Loc * State -> Loc * State) : Loc * State =
match expr with
  | ICon (c, xs, ru) ->
      let fields = xs |> List.map (fun x -> env[x])
      match ru with
      | None -> alloc (VCon (c, fields)) state |> cont
      | Some r -> allocWithReuse env[r] c fields state |> cont
  ...
    ```
  ]
) <fig:interpreter-implementation>

In @fig:interpreter-implementation, `allocWithReuse` consumes the reuse token. If it has a `ReuseTarget`, a reference count of one, and the same number of fields as the new constructor, we store the result at the `ReuseTarget`. Otherwise we allocate a fresh location. 

/*
Because our interpreter models the heap with an immutable F\# `Map`, on successful reuse it creates a new `HeapEntry` for the result and stores it under the original integer key in an updated map. The old and new constructor values are separate F\# objects whose storage is managed by the .NET runtime. Because we do not utilize direct memory access, reusing a location therefore still requires the allocation cost that updating the original constructor in place would avoid.
*/

/*
== Materials

Introduce the data, samples, or inputs of your study, and cite their sources
@lee2022. When you refer to a figure or table, use a cross-reference so the
number stays correct if you reorder things: the overall design is summarised in
@fig:method-overview.

#figure(
  image("../figures/placeholder.svg", width: 80%),
  caption: flex-caption(
    [A schematic overview of the method. This is the long caption that appears
     beneath the figure; it should explain what the figure shows well enough to
     stand on its own, without repeating the body text. Replace the placeholder
     image with your own diagram or plot.],
    [Schematic overview of the method],
  ),
) <fig:method-overview>

== Procedure

Lay out the steps of your method in order. Short commands and identifiers can be
written inline, like running `typst compile main.typ`, while longer listings go
in a fenced code block, which the template renders on a shaded background:

```python
def rollup(records, ranks):
    """Aggregate raw records up a taxonomic (or any) hierarchy."""
    totals = {}
    for record in records:
        for rank in ranks:
            totals.setdefault(rank, 0)
            totals[rank] += record.count
    return totals
```

Multi-panel figures are built by placing several images (or panels) in a `grid`
inside a single `#figure`, so they share one number and one caption
(@fig:two-panel).

#figure(
  grid(
    columns: 2,
    column-gutter: 6pt,
    image("../figures/placeholder.svg", width: 100%),
    image("../figures/placeholder.svg", width: 100%),
  ),
  caption: flex-caption(
    [A two-panel figure. *(A)* The first panel. *(B)* The second panel. Refer to
     individual panels as @fig:two-panel\A and @fig:two-panel\B in the text.],
    [A two-panel figure],
  ),
) <fig:two-panel>

== Analysis

Explain how the data were processed and analysed. Tables use booktabs-style
rules (a heavier rule under the header, light rules between rows) and, unlike
figures, place their caption above the table:

#figure(
  table(
    columns: (auto, 1fr, auto),
    align: (left, left, right),
    table.header([*Parameter*], [*Description*], [*Value*]),
    [`threshold`], [Minimum score to keep a record], [0.80],
    [`window`], [Size of the sliding window], [50],
    [`seed`], [Random seed for reproducibility], [42],
    [`workers`], [Number of parallel workers], [8],
  ),
  caption: flex-caption(
    [Parameters used in the analysis. Values are illustrative; document the
     settings needed to reproduce your results.],
    [Analysis parameters],
  ),
) <tab:parameters>

State any assumptions and how you validated the results, so the reader can judge
their reliability @nakamura2023.
*/
