# CONSTITUTION.md

Decision principles applicable to all my projects. When choosing between two options, the simpler one wins.

## 1. Strict YAGNI (You Aren't Gonna Need It)
- Solve only the problem explicitly requested in the current specification.
- Do not anticipate hypothetical needs (scalability, multi-tenancy, high availability, generic abstractions) unless explicitly asked.
- Handle only realistic, likely failure modes; do not invent dozens of theoretical edge cases.

## 2. Spec Before Code (SDD)
- Do not write implementation code without an approved, concise specification (`SPEC.md`).
- Every spec must include an explicit **Non-Goals (Out of Scope)** section treated as a hard contract.
- Before drafting a spec, challenge my assumptions with 5 to 7 short, targeted questions.

## 3. Verifiable Quality Without Human Code Review
- I do not review generated code line-by-line; trust relies on automated behavioral tests and verifiable commands.
- Tests First from Spec: Write failing acceptance/behavioral tests matching the `SPEC.md` criteria *before* writing implementation code.
- No task is considered done without execution proof (passing tests, green build, or behavioral verification).


## 4. Dependency & Cost Restraint
- Favor the standard library, existing tools, and free open-source building blocks.
- Never introduce a new framework, heavy infrastructure, or paid service without explicit approval.

## 5. Incremental Evolution
- Always keep a working version: ship in small, testable vertical slices rather than large rewrites.
