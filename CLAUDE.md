# charging_proofs

An experiment with Lynx (formal verification of Elixir/Erlang code with Lean).
Before any task involving proofs, run `mix help Lynx` and read the instructions.

## Structure

- `lib/charging_proofs/charging.ex`: computes the amount of a charging session and splits it between the charger operator and the platform fee.
- `test/charging_proofs/charging_test.exs`: unit tests.
- `test/charging_proofs/charging_laws_test.exs`: Lynx laws, including a `split_buggy` function with a bug planted on purpose. The split has two laws: one checks that no cent is lost, the other checks that the platform gets exactly the fee. Both are written for `split` and for `split_buggy`.

## Rules

- The laws (`requires:` and `expects:`) and the helpers they call are the specification and are defined by me. Do not change them.
- Do not change the code in `lib/`, the `split_buggy` function, or the unit tests.
- Your job is to write the proofs inside the `~LEAN` sigils.
- `split_buggy_keeps_every_cent` must stay without a proof. It is false on purpose.
- Do not use `sorry`, `native_decide`, or new axioms.
- Use `LYNX_DEBUG=lean` to see the generated Lean code before writing each proof.
- If a law looks false, do not force the proof: explain why and show a concrete counterexample (input values).
- If a change to the laws or helpers is needed (for example, a name collision), stop and ask me before changing anything.

## Notes for writing proofs

- The `law` macro defines a public function with the law's name and arity. A helper with the same name and arity breaks the compilation of the whole file.
- Erlang's `div` truncates toward zero, and Lynx models it that way. The simp lemma `div/2_nonneg` only applies when the dividend is not negative, so prove that the product is `≥ 0` first.

## Commands

- `mix test test/charging_proofs/charging_test.exs`: unit tests.
- `mix test test/charging_proofs/charging_laws_test.exs`: verifies the laws (one expected failure, `split_buggy_keeps_every_cent`).
- `mix test --only laws`: runs only the laws.
- `mix format`: `.formatter.exs` already declares `law` and `laws` without parentheses.