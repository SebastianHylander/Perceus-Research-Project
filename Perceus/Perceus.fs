module Perceus

open Lang

type Context = {borrowed : IId Set; owned : IId Set}

let is_owned x c = Set.contains x c.owned

let is_borrowed x c = Set.contains x c.borrowed

let owned_size c = Set.count c.owned

let is_empty_owned = owned_size >> (=) 0

let get_owned c = c.owned

let get_borrowed c = c.borrowed


let rec perceus (e : IExpr) (ctx : Context) : IExpr = 
    match e with    
    | IVar x when owned_size ctx = 1 && is_owned x ctx -> IVar x // SVAR
    | IVar x when is_empty_owned ctx && is_borrowed x ctx -> Dup (x, IVar x) // SVAR-DUP
    | IVar _ -> failwith "forbidden: IVar"
    
    | ICon(t, list, ru) -> // SCON
        let ys = // multiset difference
            List.foldBack (fun id (l, s) -> 
            if Set.contains id s then 
                l, Set.remove id s
            else 
                id :: l, s
            ) list ([], get_owned ctx) |> fst
        List.fold (fun acc e -> Dup(e, acc)) (ICon(t, list, ru)) ys

    | ILam(x, e, free) when Set.contains x free -> // SLAM
        let ys = Set.remove x free
        let d1 = Set.difference ys (get_owned ctx)
        assert Set.isSubset d1  (get_borrowed ctx) // From invariant that fv(𝑒) ⊆ Δ ∪ Γ
        let e' = perceus e {borrowed = Set.empty; owned = Set.add x ys}
        Set.fold (fun acc x' -> Dup (x', acc)) (ILam(x, e', ys)) d1

    | ILam(x, e, free)  -> // SLAM-D
        let ys = Set.remove x free
        let d1 = Set.difference ys (get_owned ctx)
        assert Set.isSubset d1  (get_borrowed ctx)
        let e' = perceus e {borrowed = Set.empty; owned = ys}
        Set.fold (fun acc x' -> Dup (x', acc)) (ILam(x, Drop(x, e'), ys)) d1

    | IApp(e, x) when is_owned x ctx -> // SAPP
        let e' = perceus e {borrowed = Set.add x (get_borrowed ctx); owned = Set.remove x (get_owned ctx)}
        IApp(e', x) 

    | IApp(e, x) when is_borrowed x ctx -> // SAPP-DUP
        let e' = perceus e ctx
        Dup(x, IApp(e', x)) 

    | IApp _ -> failwith "forbidden: IApp"

    | ILet(x, e1, e2, free) when Set.contains x free -> // SLET (with fv(e2) = free)
        let gamma2 = Set.intersect (get_owned ctx) free
        let e1' = perceus e1 {borrowed = Set.union (get_borrowed ctx) gamma2; owned = Set.difference (get_owned ctx) gamma2}
        let e2' = perceus e2 {borrowed =  get_borrowed ctx; owned = Set.add x gamma2}
        ILet(x, e1', e2', Set.remove x free)

    | ILet(x, e1, e2, free)  -> // SLET-D
        let gamma2 = Set.intersect (get_owned ctx) free
        let e1' = perceus e1 {borrowed = Set.union (get_borrowed ctx) gamma2; owned = Set.difference (get_owned ctx) gamma2}
        let e2' = perceus e2 {borrowed =  get_borrowed ctx; owned = gamma2}
        ILet(x, e1', Drop(x, e2'), free)

    | IMatch(x, l) -> // SMATCH
        let l' = 
            List.foldBack (fun  (p, e) acc -> 
                let _, zs = p
                let fv_ei = Normalization.free_vars e
                let combined = Set.union (get_owned ctx) (Set.ofList zs)
                let gamma_i = Set.intersect fv_ei combined
                let gamma_i' = Set.difference combined gamma_i
                let e' = perceus e {borrowed =  get_borrowed ctx; owned = gamma_i}

                let e'' = Set.fold (fun acc x -> Drop(x, acc)) e' gamma_i'
                (p, List.fold (fun acc x -> Dup(x, acc)) e'' zs) :: acc
            ) l []
        IMatch(x, l')

    | Dup(_, _) -> failwith "Not Implemented"
    | Drop(_, _) -> failwith "Not Implemented"
    | DropRu(_, _, _) -> failwith "Not Implemented"
