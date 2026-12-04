# charging_proofs

A small experiment with [Lynx](https://github.com/josevalim/lynx), which formally verifies Elixir code using the Lean proof assistant, applied to an example from EV charging.

EV stands for electric vehicle. Instead of going to a gas station, EV drivers recharge their cars at charging stations (chargers) in places like malls, parking lots, companies and highways. Usually three parts are involved: the **drivers**, who use an app to find a charger, start a charging session and pay for it; the **charger operators**, the companies that own and run the chargers; and the **charging platform**, the software that connects both sides and handles payments. A session is charged by the energy delivered to the car, in kWh, and the platform splits the money between the operator and its own fee.

This is a domain where money logic matters. With thousands of sessions a day, a rounding error of one cent per session becomes a real reconciliation problem. That makes it a good place to prove properties instead of only testing examples.

The idea of the experiment: a human writes the **laws** (what "correct" means), an AI agent writes the **proofs**, and Lean checks them. If a proof is wrong, Lean rejects it, so there is no need to trust the agent.

## The code

`lib/charging_proofs/charging.ex` is a simplified version of what a charging platform could use:

- `session_amount/2`: the amount of a charging session in cents (energy in Wh × price in cents per kWh, rounded down).
- `split/2`: splits the amount between the charger operator and the platform fee (in basis points, 250 = 2.5%).

All values are integers (cents, Wh, basis points), so there are no floating point errors.

## The laws

Written in Elixir in `test/charging_proofs/charging_laws_test.exs`:

| Law | Property | Result |
|---|---|---|
| `amount_is_non_negative` | the session amount is always a non-negative integer | ✅ proved |
| `more_energy_never_costs_less` | for the same price, more energy never costs less | ✅ proved |
| `split_keeps_every_cent` | `operator + platform == amount`, both non-negative, for any amount and any fee from 0% to 100% | ✅ proved |
| `split_platform_gets_exact_fee` | the platform gets exactly the fee, rounded down: `platform * 10_000 <= amount * fee_bps < (platform + 1) * 10_000` | ✅ proved |
| `split_buggy_keeps_every_cent` | the same as `split_keeps_every_cent`, for a version with a planted bug | ❌ not provable (the law is false) |
| `split_buggy_platform_gets_exact_fee` | the same as `split_platform_gets_exact_fee`, for the version with the planted bug | ✅ proved |

The proven laws hold for **every** input that satisfies `requires:`, not only for the values used in tests.

### Why two laws for the split

`split_keeps_every_cent` alone is a weak law. It checks that no cent is lost, but not who gets each cent. A split that gives the whole amount to the platform would also pass it, because `operator + platform` would still be equal to the amount.

`split_platform_gets_exact_fee` closes this gap. It pins the platform share to the fee, rounded down, which also means that the rounded cent stays with the operator. Together, the two laws describe the split completely: the platform gets exactly the fee, and the operator gets the rest.

## The planted bug

The test file has a `split_buggy/2` function that rounds both sides separately:

```elixir
platform = div(amount * fee_bps, 10_000)
operator = div(amount * (10_000 - fee_bps), 10_000)
```

A unit test with a round value passes: `split_buggy(10_000, 250) == {9_750, 250}`.

But the law does not hold. The agent could not close the proof and showed a counterexample: a R$ 19.99 session (`1_999` cents) with a 2.5% fee becomes `{1_949, 49}`, and `1_949 + 49 = 1_998`. One cent is lost. This case is recorded as a unit test too.

The correct `split/2` avoids it by computing the operator part as `amount - platform`. For the same session, it returns `{1_950, 49}`.

The buggy version still passes `split_buggy_platform_gets_exact_fee`, because it computes the platform share exactly like `split/2`. The bug is only on the operator's side. This shows why one law is not enough:

| Law | `split` | `split_buggy` |
|---|---|---|
| `keeps_every_cent` | ✅ proved | ❌ counterexample |
| `platform_gets_exact_fee` | ✅ proved | ✅ proved |

Because of `split_buggy_keeps_every_cent`, the laws test file always ends with one failure. This is on purpose.

## Why not just a better test?

For this bug, a unit test with `split(1_999, 250)` would be enough. But you only write that test if you already suspect that uneven values are a problem. Unit tests check the cases you thought of.

| Approach | What it guarantees |
|---|---|
| Unit tests | the examples you wrote |
| Property-based tests (for example, StreamData) | the property holds for hundreds or thousands of random inputs |
| Proof (Lynx) | the property holds for **every** input that satisfies `requires:` |

A property-based test would probably catch this bug too, and with much less effort. A proof is useful when a bug only happens with rare combinations of values that a random generator may not pick, and when the code was written by AI, because Lean checks the proof and there is no need to trust the agent.

Proofs also have a cost: they must be updated when the code changes, and they only cover pure logic. For most code, unit tests plus property-based tests are enough. Proofs make sense for the most critical parts, like money calculations.

The project still keeps unit tests with exact values, like the rounded cent and the 0% and 100% fees. They document the behavior with concrete examples, they are fast, and they run without Lean.

Lynx laws are also plain Elixir functions, so the same law can be called from regular tests with random inputs, as a property-based test.

## How the proofs were written

The proofs inside the `~LEAN` sigils were written by Claude Code, following the rules in `CLAUDE.md`: it could not change the laws (`requires:` and `expects:`), the code in `lib/`, `split_buggy`, or the unit tests, and it could not use `sorry`, `native_decide`, or new axioms.

One detail came up in the proofs: Erlang's `div` truncates toward zero, and Lynx models it that way. So the proofs first show that the product (`amount * fee_bps`) is not negative. After that, the division works as rounding down, and Lean's `omega` tactic closes the inequalities.

## Results

- Lean verification: about 0.5 s for the four proofs in the main group, and about 0.35 s for the buggy group (`LYNX_CACHE=0`).
- Independent kernel check of the main group (`lake check --paranoid`): about 22 s. Six kernels accepted the four proofs (Lean paranoid, Lean default, lean4lean, nanoda, con-leche and con-ron), using only the standard axioms `propext`, `Quot.sound` and `Classical.choice`.

Checked with Elixir 1.19.7, Erlang/OTP 27, Lynx 0.2.0 and Lean 4.36.0. Proofs are tied to the compiled code, so upgrading Elixir, OTP or Lynx may require updating them.

## Setup and running

### What you need

- **Elixir 1.19+** (this project was checked with Elixir 1.19.7 and Erlang/OTP 27).
- **Lean**, the proof assistant that checks the proofs. Lean is a functional programming language and a proof checker: its small kernel verifies every step of a proof and rejects anything that does not hold. Lynx translates the Elixir code to Lean, and the laws become Lean theorems.
- **Elan**, Lean's version manager (similar to `asdf` or `nvm`). You do not install Lean by hand: Elan downloads the right version for you.

### 1. Install Elan

On Linux or macOS:

```bash
curl https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh -sSf | sh
```

Accept the default installation. Elan adds `~/.elan/bin` to your `PATH` in your shell profile, which is loaded on the next login. To use it in the current terminal:

```bash
source $HOME/.elan/env
```

For other systems, see the [Elan README](https://github.com/leanprover/elan).

### 2. Get the Lean version used by this project

The `lean-toolchain` file at the root of the project pins the Lean version (`leanprover/lean4:v4.36.0`, the same one Lynx uses). Inside the project folder, run:

```bash
lake --version
```

The first time, Elan downloads that Lean version. After that, every `lean` or `lake` command in this folder uses it.

### 3. Fetch and compile

```bash
mix deps.get
MIX_ENV=test mix compile
```

Lynx is a test-only dependency (`only: :test`). The first compilation also builds Lynx's Lean library, which takes a few minutes.

### 4. Run the tests and the laws

```bash
mix test test/charging_proofs/charging_test.exs        # unit tests
mix test test/charging_proofs/charging_laws_test.exs   # laws (one expected failure, the planted bug)
```

To see the generated Lean code and verification times:

```bash
LYNX_DEBUG=lean LYNX_CACHE=0 mix test test/charging_proofs/charging_laws_test.exs
```

The translated `.lean` files are written to `tmp/`, which is ignored by Git.

To run the independent kernel checks:

```bash
LYNX_EXPORT=tmp/export mix test test/charging_proofs/charging_laws_test.exs
lake --dir deps/lynx/Lean check --paranoid \
  --from-export tmp/export/ChargingProofs.ChargingLawsTest/laws-charging-session-pricing.ndjson
```

The checkers run in a `bwrap` sandbox, which is available on Linux.

### Editor notes

- Lynx needs `lake` in the `PATH` when it compiles. If your editor compiles the project in the background (for example, editors that use ElixirLS, which compiles in the `test` environment by default), start the editor from a terminal where `~/.elan/bin` is already in the `PATH`. Otherwise it fails to compile Lynx. Another option is to make the language server compile in the `dev` environment, where Lynx is not included. With ElixirLS in VS Code, that is `"elixirLS.mixEnv": "dev"` in `.vscode/settings.json`.
- `law` and `laws` are written without parentheses. `.formatter.exs` declares them in `locals_without_parens`, so `mix format` keeps that style.

### Writing your own laws

To try Lynx on your own code, add a laws file next to your unit tests (for example `test/my_app/my_module_laws_test.exs`) with `use Lynx.Case`, and write `law` entries with `requires:`, `expects:` and an empty `proof: ~LEAN"""` sigil. Then ask your coding agent to run `mix help Lynx` and write the proofs. `CLAUDE.md` in this project shows the rules used here.

The `law` macro also defines a public function with the law's name and arity. So a helper used in `expects:` must have a different name, or the file does not compile. In this project, the law `split_platform_gets_exact_fee` uses the helper `platform_gets_exact_fee`.

## Limits

- Lynx is still early, and the author expects bugs and gaps.
- It cannot prove anything that involves external systems, like a database or the network. It only proves pure logic. A system that uses a database can still have its pure parts proven, like the money calculations in this project, which would live inside a normal Phoenix and Ecto app.
- A proven law is only as good as the law itself. A weak law can be true while the code is still wrong, so the laws need careful review. `split_keeps_every_cent` is an example in this project: it was proved, but it did not check who gets each cent until `split_platform_gets_exact_fee` was added.