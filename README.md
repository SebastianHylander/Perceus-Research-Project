# Perceus-Research-Project

This repository contains the source code and material used for our Research Project about the Perceus algorithm w. drop-guided reuse.

Our .NET project can be found in `./Perceus`.
To run an example of a program, make sure that you have .NET and simply write `dotnet run` from the .NET projects root.

To see examples of the transformations that happens to a program when the algorithms run go to branch `dev` and run the project from there. This will print a few example-programs, how they look after Normalization, how the look after adding `dup` and `drop` operations by Perceus and how they look after potentially makind `drop`s into `dropru`s after drop-guided reuse.

## Parsing and Lexing
Parsing and lexing is done with fslexyacc, defined in the Parsing/Lex.fsl and Parsing/Parse.fsy. They can be compiled to fs files with the following commands:

`fslex --unicode --module Lex Parsing/Lex.fsl`
`fsyacc --module Parse Parsing/Parse.fsy`