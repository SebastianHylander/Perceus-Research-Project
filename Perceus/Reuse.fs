module Reuse

open Lang
open ReuseMonad



let get_var_of_size x sizes = Map.tryFindKey (fun _ v -> v = x) sizes

let add_drops r_list e = List.fold (fun acc ri -> Drop(ri, acc)) e r_list

let map_intersect (a: Map<'a, 'b>) (b: Map<'a, 'd>) = Map.filter (fun k _ -> b.ContainsKey k) a
let map_difference (a: Map<'a, 'b>) (b: Map<'a, 'd>) = Map.filter (fun k _ ->  not (b.ContainsKey k) ) a

let rec _reuse (s: Map<IId, int>)(e : IExpr) (r: Map<IId, int>): (IExpr * Map<IId, int>) statemonad = 
    match e with
    | Drop(x, e) -> // RDROP-REUSE && RDROP1 && RDROP2
        match s.TryFind x with
        | None ->  _reuse s e r >>= fun (e', r') -> //RDROP1
            ret ( Drop(x, e'), r')
        | Some n -> 
            inc_counter_monad () >>= fun r_key -> 
            _reuse s e (Map.add r_key n r) >>= fun (e', r') ->
            if Map.containsKey r_key r' then // RDROP2
                ret ( Drop(x, e'), Map.remove r_key r')
            else // RDROP-REUSE
                ret ( DropRu(x, r_key, e'), r')
        

    | ILet(x, e1, e2, free) -> // Choice point 2: reuse in e1 or e2.
        _reuse s e1 r >>= fun (e1', r') -> 
        _reuse s e2 r' >>= fun (e2', r'') -> 
        ret (ILet(x, e1',e2', free), r'')


    | IMatch(x, l) -> // RMATCH
            l |> List.map (fun ((c, ids), ei) -> 
                    let s' = (Map.add x ids.Length s) 
                    _reuse s' ei r >>= fun (ei', ri') ->
                        ret (((c, ids), ei'), ri')
            ) |> sequence >>= fun result ->
                let _, r_list = List.unzip result
                let r' = List.fold map_intersect r_list[0] r_list
                let with_drops = result |> List.map (fun (((c, ids), ei), ri) -> 
                    let ei' = ei |> add_drops (map_difference ri r' |> Map.keys |> List.ofSeq) 
                    (c, ids), ei'
                )
                ret (IMatch(x, with_drops), r')
          
    | IVar _ -> ret (e, r) // RVAR

    | ICon(c, list, ru) ->  
        if Option.isSome ru then failwith "Con already has reuse token" else
        match get_var_of_size list.Length r with
        | Some x ->   // RCON-Reuse
            ret (ICon(c, list, Some x), Map.remove x r)
        | None -> ret (e, r) // RCON

    | IApp(e, x) -> // RAPP
        _reuse s e r >>= fun (e', r') -> ret (IApp(e', x), r')

    | ILam(x, e, free)-> // RLAM (reaches into monad in non-nice way)

        _reuse s e Map.empty >>= fun (e', r') ->
            assert (r'.Count = 0)
            ret (ILam(x, e', free), r)
        

    | Dup(x, e) ->  // RDUP
        _reuse s e r >>= fun (e', r') -> ret (Dup(x, e'), r')

    | DropRu(x, reuse_var, e) -> // RDROPRU
        _reuse s e r >>= fun (e', r') -> ret (DropRu(x, reuse_var, e'), r')

let rec reuse (s: Map<IId, int>)(e : ITopExpr) (r: Map<IId, int>): (ITopExpr * Map<IId, int>) statemonad = 
    match e with
    | IFun(x, e, topE) ->
        _reuse s e r >>= fun (e', r') ->
        reuse s topE r' >>= fun (topE', r'') ->
            ret (IFun(x, e', topE'), r'')
        
    | ICont e -> 
        _reuse s e r >>= fun (e', r') ->
            ret (ICont e', r')


