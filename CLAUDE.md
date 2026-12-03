# charging_proofs

An experiment with Lynx (formal verification of Elixir/Erlang code with Lean).
Before any task involving proofs, run `mix help Lynx` and read the instructions.

## Structure

- `lib/charging_proofs/charging.ex`: computes the amount of a charging session and splits it between the charger operator and the platform fee.
- `test/charging_proofs/charging_test.exs`: unit tests.
- `test/charging_proofs/charging_laws_test.exs`: Lynx laws, including a `split_buggy` function with a bug planted on purpose.

## Rules

- The laws (`requires:` and `expects:`) are the specification and are defined by me. Do not change them.
- Do not change the code in `lib/`, the `split_buggy` function, or the unit tests.
- Your job is to write the proofs inside the `~LEAN` sigils.
- Do not use `sorry`, `native_decide`, or new axioms.
- Use `LYNX_DEBUG=lean` to see the generated Lean code before writing each proof.
- If a law looks false, do not force the proof: explain why and show a concrete counterexample (input values).

## Commands

- `mix test test/charging_proofs/charging_test.exs`: unit tests.
- `mix test test/charging_proofs/charging_laws_test.exs`: verifies the laws.
- `mix format`: `.formatter.exs` already declares `law` and `laws` without parentheses.