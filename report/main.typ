// ============================================================================
//  Master's Thesis — main document
//
//  Compile with:   typst compile main.typ
//  Live preview:   typst watch main.typ
//
//  This file wires the front matter + chapters + back matter together through
//  the `classic-msc-thesis` template. Replace the placeholder content with your
//  own; the order of sections is fixed by the template, so you only edit
//  content here (and in the chapters/ files).
// ============================================================================

#import "@preview/classic-msc-thesis:0.1.0": thesis, abbrev-table, flex-caption

#show: thesis.with(
  // ---- metadata ----
  title: "Reference Counting w. Drop-Guided Reuse in a Modest Functional Language",
  // subtitle: "An optional subtitle",
  author: "David Alexander Feldner, Niklas Zeeberg Hessner Christensen & Sebastian Cloos Hylander\n\ndafe@itu.dk, nizc@itu.dk, sehy@itu.dk",
  degree: "MSc in Computer Science",
  university: "The IT-University of Copenhagen",
  supervisor: "Patrick Bahr",
  date: datetime.today(),

  // Title-page logos. By default these are placeholder boxes so the template
  // compiles out of the box. Replace them with your real logo files, both sized
  // to the same height, e.g.:
     logo: image("images/itu_logo.jpg", height: 1.7cm),
  //   logo-secondary: image("figures/institute-logo.png",  height: 1.7cm),
  // Set either (or both) to none for a text-only header.
  /*
  logo: rect(width: 3.6cm, height: 1.7cm, stroke: 0.5pt + luma(160), radius: 2pt)[
    #align(center + horizon)[#text(size: 8pt, fill: luma(130))[University logo]]
  ],
  logo-secondary: rect(width: 3.2cm, height: 1.7cm, stroke: 0.5pt + luma(160), radius: 2pt)[
    #align(center + horizon)[#text(size: 8pt, fill: luma(130))[Institute logo]]
  ],*/

/*   acknowledgments: [
    Use this section to thank the people and institutions that supported your
    work: your supervisor and tutor, your research group or department, funding
    bodies, and anyone who helped along the way. Keep it warm but concise — a few
    short paragraphs are plenty.

    A second paragraph can acknowledge family and friends. This block is optional:
    set `acknowledgments: none` in `main.typ` to omit it entirely.
  ], */

  abstract: [
    The precise reference counting algorithm Perceus can be used to produce garbage-free reference counted programs. Perceus has later been reformalised and extended with reuse analysis with a drop-guided reuse algorithm. Extending Perceus with drop-guided reuse results in the program no longer being garbage-free but instead has been formalized as frame-limited, meaning that each function-call in the program only results in a constant overhead of memory. In this paper we record the process of implementing a minimal functional programming language based on the linear resource calculus introduced together with Perceus. We adapt the logical derivation rules for Perceus into a syntax directed form. The syntax directed rules are used to apply Perceus to our language. Afterwards, we adapt a drop-guided reuse algorithm by rewriting it as a set of deterministic declarative rules and implement the analysis as a separate pass over our program. Finally we implement an interpreter for our language based on the heap semantics defined together with drop-guided reuse. The result of our implementation is a program in an intermediate language with added dup, drop and reuse operations that can run in our reference-counting interpreter.
  ],
  /*[
    The abstract is a self-contained summary of the whole thesis, usually between
    200 and 350 words. State the problem and its context, what you did, the main
    results, and why they matter, in a single unbroken passage that a reader can
    understand without the rest of the document.

    Open with the motivation and the gap your work addresses. Then describe your
    approach at a high level — enough for the reader to grasp the method without
    the detail of the Methodology chapter. Close with your principal findings,
    expressed concretely, and one sentence on their significance. Avoid citations,
    undefined abbreviations, and figures here; the abstract must stand on its own.
  ],*/
  //keywords: [perceus, reuse-analysis, functional-programming],


  // ---- toggles (all default to on) ----
  show-toc: true,
  show-list-of-figures: false,
  show-list-of-tables: false,
  heading-numbering: true,

  // ---- back matter ----
  bibliography: bibliography("references.bib", style: "apa"),
  appendix: include "chapters/05-appendix.typ",
)

// ---- main-matter chapters (arabic numbered) ----
#include "chapters/01-introduction.typ"
#include "chapters/02-methodology.typ"
#include "chapters/03-results.typ"
#include "chapters/04-discussion.typ"
