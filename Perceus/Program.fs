open Lang
open Normalization
open Monad
open Perceus
open Reuse
open State
open Interpreter
let unit x = Con(x, [])

let e1 = Lam ("x", Con("42", []))

let n1 = ILam(0, ICon("42", [], None), Set.empty) 

let e2 = Let("x", Con("42", []), App(App(Var "take", Var "x"), Var "x"))

let n2 = ILet (0, ICon("42", [], None), IApp(IApp(IVar 2, 0), 0), Set.empty) // free vars not correct

let e3 = Con("Cons", [
  unit "1"; 
  Con("Cons", [
    unit "2"; 
    Con("Cons", [
      unit "3"; 
      unit "nil"
    ])
  ])
])

let map : TopExpr =
    Fun("map",
        Lam("xs",
            Lam("f",
                Match(
                    Var "xs",
                    [
                        ("Cons", ["x"; "xx"]),
                         Con("Cons", [
                             App(Var "f", Var "x");
                             App(App(Var"map", Var "xx"), Var "f") 
                         ]);

                        ("Nil", []),
                         Con("Nil", [])
                    ]
                )
            )
        ),
        Cont(Var "map")
    )

let appMapExample = 
    // List [0, 1]
    let list = Con("Cons", [unit "Zero"; Con("Cons", [ Con("Succ", [unit "Zero"]); unit "Nil" ]) ])
    // Function that increments 1 elements
    let increment = Lam("x", Con("Succ", [Var "x"]))
    
    match map with
    | Fun (n, f, _) ->
        Fun(n, f, Cont(
                // With map as top level function, call map with list and increment function
                App(App(Var "map", list), increment)
            ))
    | _ -> failwith "map not of expected form"

let make_even =
    Fun("makeeven", 
        Lam("i", Match(
            Var "i", 
            [("Succ", ["i'"]), 
                Con("Succ", [App(Var "makeeven2", Var "i'")]);
             ("Nil", []), 
                Con("Nil", [])
            ])), 
        Fun("makeeven2", 
            Lam("i", Match(
                Var "i", 
                [("Succ", ["i'"]), 
                    Con("Succ", [App(Var "makeeven", Var "i'")]);
                ("Nil", []), 
                    Con("Succ", [Con("Nil", [])])
                ]
            )
        ), Cont(App(Var "makeeven", Con("Succ", [Con("Succ", [Con("Succ", [Con("Nil", [])])])]))))
    )


let run (SM(f)) = 
    f (State.new_state ())

let normalized, _ = run (normalize appMapExample)
let perceusExpr = perceus normalized {top=Set.empty; borrowed = Set.empty; owned = Set.empty}

let (reuseExpr, reuse_vars), reuse_st =  ReuseMonad.run (reuse Map.empty perceusExpr Map.empty)

printfn "%A" (Interpreter.run perceusExpr)