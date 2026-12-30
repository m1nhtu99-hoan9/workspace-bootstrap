# C# taste: how Thomas wants C# written and reviewed

**Load when:** you write, review or plan C# in a domain-style API host.
**Skip when:** the file is generated (`Generated/`), or the change is a one-line fix with no new type.
**Status:** v0.1, working rules for C# API services.

## Answer first (the rules)

1. **The team's existing pattern wins over taste.** Before you add a shape, find the same job in a merged file of
   the API repo and copy it. Taste decides only where no team pattern exists, and a new shape is named in the PR
   body as new. *Why: prefer an existing team `enum` plus `[Description]` plus `ParseCode` convention over introducing
   a new smart-enum pattern; sibling features keep their own style, do not unify them unasked.*
2. **Immutable data, F#-style.** `sealed record` for values and commands, primary constructors for `sealed`
   services, no setters on domain types. *Example: `CreateItemCommand` as a `sealed partial record`.*
3. **Closed outcomes are types, consumed with exhaustive matching.** A failure the caller can fix is a returned
   value (`Either<TLeft, TRight>` in `Common/Either.cs`); a broken invariant throws. The impossible arm
   throws `UnreachableException`, not `InvalidOperationException`. Keep the stack trace of an exception returned
   as a value with `ExceptionDispatchInfo`. *Example: `Either.cs`, `CreateItemFailure`.*
4. **Claim a design benefit as a design benefit.** `Either` buys explicit outcomes, not speed: a failure still
   throws once at the controller so the shared middleware writes the error body. Argue performance only with a
   measurement.
5. **Behaviour lives on the type it is about.** No `static class XMapper` or `XPreCheck`; a conversion or a rule
   is a method or a factory on its own type. *Why: a static mapper undermines code cohesion.*
6. **Validate at the edge through a validating factory.** FluentValidation rules carry an `ErrorDefinition` in
   `WithState`; `Command.Factory.Create` turns the first failure into `Either.Left`. The error registry is a static
   class of `ErrorDefinition` values that mirrors the published contract. *Why: the shared middleware expects that
   error shape. Example: `CreateItemCommand_Factory.cs`.*
7. **A domain-style API host forwards; it does not invent.** No new validation codes, no pre-check, no "explain after"
   reads. Every error code comes from the published contract; when a code is not present in the upstream service or
   the contract, ask the contract author.
8. **Leave infrastructure code alone.** Do not change the generated HTTP client or shared runtime for a
   feature change unless the PR explains why it must change.
9. **One type per file, nested types in partial files.** For example `CreateItemCommand_Factory.cs` and
   `CreateItemCommand_CreateDetails.cs`.
10. **Observability is part of the feature.** Each decision case writes its own span tags and one log line; the
    controller owns the span and the HTTP edge. *Example: `CreateItemDecision`.*
11. **Comments.** Inside a method body: one line of why, no "we" or "I", no design story. The XML doc carries the
    longer explanation, written for a reader who has not met the technique (link the idiom, as `Either.cs` links
    its source). A `<see cref>` names its class, so the hover in the IDE resolves.
12. **Tests.**
    - Group related assertions with `Assert.Multiple`. Drop an assertion that no mutation of the code would fail.
    - Fixtures are typed C# objects serialised with the JSON encoder to `byte[]`, never hand-written JSON strings,
      and edge cases belong in the fixture data, not in a helper such as `Utf8(string json)`.
    - Shape fixtures from real integration-test response bodies, not from the contract's example values.
    - A test stub declares its route responses in the test. The handler only dispatches and records calls; a
      callback that still branches does not count.
15. **Check the toolchain before a language feature.** Read the `TargetFramework` and `LangVersion` before you
    reach for a preview feature such as union types (not available on `net10.0` without preview).
13. **Words in code and PRs.** "Discrepancy" or "known difference", not "bug", for a gap between two owners'
    artefacts; name system components by their published names, not nicknames.
14. **Do not over-engineer.** Security, concurrency or performance edges you did not solve go in a PR review
    comment titled `🤖 Generated Review: <summary>` for the team, not into extra code.

## Lenses

- `object-design-principles.md` (Aniche) for class and dependency shape; `functional-design-principles.md` for the
  Aniche vs Granin decision rule. The team paradigm is OO with records and validators, so rule 1 binds first.
