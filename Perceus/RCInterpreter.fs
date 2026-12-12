module Interpreter

open Lang

// ----- HELPER TYPES -----
type Loc = int

type Env = Map<IId, Loc>

type Value =
    | VClosure of IId * IExpr * Env
    | VCon of IC * Loc list

type HeapEntry = {
    rc: int
    value: Value
    // A fresh dconru token reserves the old constructor's location for C_r.
    reuseTarget: Loc option
    isTopLevelFunction: bool
}

type Heap = Map<Loc, HeapEntry>

type State = {
    heap: Heap
    nextLoc: Loc
    top: Env // Top level functions
}

// ----- HELPER FUNCTIONS -----
let private allocEntry (entry: HeapEntry) (state: State): Loc * State =
    let loc = state.nextLoc

    let state' = {
        state with
            heap = Map.add loc entry state.heap
            nextLoc = loc + 1
    }

    loc, state'

let alloc value state =
    allocEntry { rc = 1; value = value; reuseTarget = None; isTopLevelFunction = false } state

let dupLoc loc state =
    // Updates reference count for given entry location
    let entry = state.heap[loc]

    let entry' = { entry with rc = entry.rc + 1 }

    { state with heap = Map.add loc entry' state.heap }

// Note this function covers: drop, dlam and dcon.
let rec dropLoc loc state =
    let entry = state.heap[loc]

    if entry.isTopLevelFunction then state
    elif entry.rc <= 0 then
        failwith $"Reference count for location {loc} is already zero."
    elif entry.rc > 1 then 
        let entry' = { entry with rc = entry.rc - 1}
        
        { state with heap = Map.add loc entry' state.heap }
    else
        // rc = 1, so this object is being freed
        let state' = { state with heap = Map.remove loc state.heap }
        match entry.value with
        // Drop for dlam
        | VClosure (_,_,closureEnv) ->
            // Drop all the free variables in the closure environment
            closureEnv |> Map.values |> Seq.fold (fun st childLoc -> dropLoc childLoc st) state'
        // Drop for dcon
        | VCon (_, fields) ->
            // Drop all the fields in the constructor
            fields |> List.fold (fun st childLoc -> dropLoc childLoc st) state'

let dropReuseLoc (loc: Loc) (state: State): Loc * State =
    let entry = state.heap[loc]
    let unitValue = VCon ("()", [])
    let tokenLoc, withToken =
        match entry.value with
        | _ when entry.rc > 1 -> // dropru
            alloc unitValue state
        | VClosure _ -> // dlamru
            alloc unitValue state
        | VCon (c, fields) -> // dconru
            let placeholders, state' = fields |> List.mapFold (fun st _ -> alloc unitValue st) state
            let target = defaultArg entry.reuseTarget loc
            allocEntry { rc = 1; value = VCon (c, placeholders); reuseTarget = Some target; isTopLevelFunction = false } state'
    // Drop the input's reference and, when unique, the references it owned.
    tokenLoc, dropLoc loc withToken

let private allocWithReuse tokenLoc c fields state =
    let token = state.heap[tokenLoc]
    let value = VCon (c, fields)
    match token.reuseTarget, token.value with
    | Some target, VCon (_, placeholders) when token.rc = 1 && List.length placeholders = List.length fields ->
        let state' = dropLoc tokenLoc state
        let entry = { rc = 1; value = value; reuseTarget = None; isTopLevelFunction = false }
        target, { state' with heap = Map.add target entry state'.heap }
    | None, VCon ("()", []) | Some _, VCon _ ->
        alloc value (dropLoc tokenLoc state)
    | _ -> invalidOp $"Expected a reuse token at location {tokenLoc}."

// ----- EVALUATION -----
[<TailCall>]
let rec _evalc (env: Env) (state: State) (expr: IExpr) (cont: Loc * State -> Loc * State): Loc * State =
    match expr with
    | IVar x ->
        let loc =
            match Map.tryFind x env with
            | Some l -> l
            | None ->
                match Map.tryFind x state.top with
                | Some l -> l
                | None -> failwith ("Unknown variable " + string x)
        (loc, state) |> cont

    | ILam (x, body, freeVars) ->
        // ClosureEnv is a subset of the current environment containing only the free variables needed by the lambda.
        let closureEnv = freeVars |> Set.fold (fun acc fv -> Map.add fv env[fv] acc) Map.empty
        // We don't call eval yet because we want the lambda to be lazy.
        alloc (VClosure (x, body, closureEnv)) state |> cont
    
    | ICon (c, xs, ru) ->
        let fields = xs |> List.map (fun x -> env[x])
        match ru with
        | None -> alloc (VCon (c, fields)) state |> cont
        | Some r -> allocWithReuse env[r] c fields state |> cont

    | IApp (f, y) ->

        // Evaluate the function expression to its heap location.
        _evalc env state f (fun (fLoc, state1) -> 
            match state1.heap[fLoc].value with
            | VClosure (x, body, closureEnv) ->
                // Evaluate the argument expression to its heap location.
                let yLoc = env[y]
                
                // dup z
                let state2 = closureEnv 
                                |> Map.values
                                |> Seq.fold (fun st loc -> dupLoc loc st)
                                state1
                // drop f
                let state3 = dropLoc fLoc state2

                // Equivalent to e[x := y]
                let bodyEnv = closureEnv |> Map.add x yLoc
                _evalc bodyEnv state3 body (fun res -> res |> cont)
            
            | _ -> failwith "Attempted to apply a non-function"
        )

    | IMatch (y, branches) ->
        match state.heap[env[y]].value with
        | VCon (c, zs) ->
            match branches |> List.tryFind (fun ((c', _), _) -> c = c') with
            | Some ((_, xs), e) ->
                if List.length xs <> List.length zs then
                    failwith (sprintf "Match pattern length mismatch in %s has %i but %i was given" c (List.length xs) (List.length zs))
                // Bind pattern variables to the constructor's field locations (this is the equivalent of e[x := z] in the paper)
                let branchEnv =
                    List.zip xs zs
                    |> List.fold (fun acc (x, loc) ->
                        Map.add x loc acc) env

                _evalc branchEnv state e (fun res -> res |> cont)
            | _ -> failwith $"No matching branch found for constructor {c}"

        | _ -> failwith "Attempted to match on a non-constructor"
    
    | ILet (x, z, e, _) ->
        _evalc env state z (fun (loc1, state') ->
            // e[x := z]
            let env' = Map.add x loc1 env
            _evalc env' state' e (fun res -> res |> cont)
        )
    | DropRu (x, r, e) ->
        let tokenLoc, state' = dropReuseLoc env[x] state
        let env' = Map.add r tokenLoc env
        _evalc env' state' e cont

    | Drop (x, e) ->
        let state' = dropLoc env[x] state
        _evalc env state' e cont

    | Dup (x, e) ->
        let state' = dupLoc env[x] state
        _evalc env state' e cont

[<TailCall>]
let rec evalc (env: Env) (state: State) (expr: ITopExpr) (cont: Loc * State -> Loc * State) =
    match expr with
    | IFun (x, z, e) ->
        _evalc env state z (fun (loc1, state') ->
            // Add as top level function
            let top' = Map.add x loc1 state'.top
            let heap' = Map.add loc1 { state'.heap[loc1] with isTopLevelFunction = true } state'.heap
            let state'' = { state' with top = top'; heap = heap' }
            // e[x := z]
            let env' = Map.add x loc1 env
            evalc env' state'' e (fun res -> res |> cont)
        )
    | ICont e -> _evalc env state e (fun res -> res |> cont)

let eval (env: Env) (state: State) (expr: ITopExpr) = evalc env state expr id

// ----- INTERPRETER -----
let interpret expr =
    let initialState = {
        heap = Map.empty
        nextLoc = 0
        top = Map.empty
    }

    eval Map.empty initialState expr

let rec showValue (loc: Loc) (state: State) : string =
    match state.heap[loc].value with
    | VCon (c, []) ->
        string c

    | VCon (c, fields) ->
        let args =
            fields
            |> List.map (fun loc -> showValue loc state)
            |> String.concat ", "

        $"{c}({args})"

    | VClosure _ ->
        "<function>"

let run expr = 
    let loc, state = interpret expr
    showValue loc state