= Discussion
== Evaluation and Limitations <sec:discussion1>
Our work goes through the process of building a simple language based around the work of Lorenzen & Leijen, following their algorithm with only minor changes and interpretations. The simplicity of the source language does of course make it inconvenient to use.  

Even though we followed the process and steps by Lorenzen & Leijen closely we did make a few deviations from their paper, either due to somewhat ambiguous or descriptions, or because we thought of potential improvements.

First we decided to store free variables of a let-bindings $e_2$ in the let-binding to simplify some checks when implementing Perceus, we decided to assign reuse tokens to `con` data constructors instead of depending on the interpreter to recognize potential reuse opportunities. We also introduced top-level functions to allow for recursion. While these changes are not exactly corresponding to Lorenzen & Leijen's definitions we believe they are all valid improvements to make the implementation nicer. 

A big limitation to our implementation is the way we get the heap size of variables when making reuse analysis, as it is currently only through $"match"$ we log the size of a variable. Lorenzen & Leijen also mentioned this as a limitation in their implementation and noted that more methods of determining these heap sizes could be added to increase the chance of reuse. Also the representation of heap-size is currently the number of items in a data-constructor, which could potentially benefit from a more detailed representation.

== Future work <sec:discussion2>
In the future, we would like to expand this algorithm to work for a more complex language. We are also interested in potentially making a language that compiles to a low level language after Perceus and reuse analysis is done instead of using an interpreter.

An improvement to the project would be using direct memory access instead of an immutable F\# map as our heap implementation. This would allow us to actually reuse constructors rather than allocating a fresh unit constructor. Lorenzen & Leijen mention in section 5.4 that this could be added as an extension to the heap semantics of their paper, but they did not include to it to simplify the formalization. This would make reuse tokens use the pointers to memory, and cons would directly override it.

It would also be beneficial to look into more methods to determine heap-size of variables potentially by using a type checker. To allow the algorithm to recognize more reuse opportunities in programs. Other representations of heap-size could also allow more versatile reuse as the way heap size in represented now is number of items in a data-constructor rather than e.g. the actual heap size in number of bytes.

== AI disclosure
Most of the codebase is written without the use of any AI, but the interpreter, as well as the lexing, parsing, and pretty printing tools on the dev branch, were written with the assistance of AI.

The paper itself is written without the use of AI. 
A few figures referenced from the papers @perceus and @frame_limited_reuse have been recreated in typst using AI, e.g. @fig:heap-semantics.

== Conclusion
This project was about implementing a language based around the Reference-counting algorithm Perceus @perceus, with the improvements, changes and the extension of drop-guided reuse introduces by Lorenzen & Leijen @frame_limited_reuse. We followed the transformations from the input language $lambda^1$ through a normalization step to the output language $lambda^(1n)$, which then received $"dup"$ and $"drop"$ -operations by the Perceus algorithm, and lastly got a reuse analysis using the drop-guided reuse algorithm introduced by Lorenzen & Leijen. This let us to derive some deterministic rules for both their Perceus derivation ruleset, which we made syntax directed as well as redefining the drop-guided reuse rules to be deterministic and to represent the implementation more closely. While we followed their paper closely we did also make some changes and interpretations that did not correspond fully to the paper, to allow for more convenient implementations or more explicit results. Lastly we followed the papers definition of heap semantics to implement an interpreter for our implementation of $lambda^(1n)$. 

/*
+ Limitations of implementation
 - Limitations of the source language itself
 - Limitations of known sizes of variables and potential ways to gather more sizes
 - Cycles (repeat some of the points made earlier)
+ Differences and improvements of our implementation
 - Explicit reuse instead of drop r; Cons #overline[x]
 - In their paper they mentioned that they wanted to be able to guarantee reuse on compile-time, we got this by assigning reuse tokens to Cons.
 - Topfunctions maybe?
+ Future work
 - Compile to low level language

*/

/*
Interpret your results here: what do they mean, how do they compare with earlier
work @jones2019 @garcia2021, and to what extent do they answer the question you
posed in the introduction? Begin with the main finding, relate it back to your
aim, and then broaden out to its wider significance.

Where your results agree with the literature, say so and explain why; where they
disagree, offer a plausible account of the difference @mueller2018. Distinguish
carefully between what the data show and what you infer from them.

== Limitations

State the limitations of your study honestly. Consider the data, the method, and
the analysis in turn, and explain how each limitation might affect the
conclusions. Acknowledging limitations strengthens a thesis rather than weakening
it — it shows you understand the boundaries of your own work.

== Future work

Suggest concrete next steps that would address the limitations or extend the
findings. Keep the suggestions specific enough that another researcher could act
on them.

== Conclusion

Close with a short, self-contained summary: restate the problem, your principal
finding, and why it matters, in a few sentences. The conclusion should leave the
reader with a clear sense of what the thesis contributes.
*/

//== Conclusion