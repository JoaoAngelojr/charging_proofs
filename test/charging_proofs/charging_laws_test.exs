defmodule ChargingProofs.ChargingLawsTest do
  use ExUnit.Case, async: true
  use Lynx.Case

  alias ChargingProofs.Charging

  laws "charging session pricing" do
    law amount_is_non_negative(energy_wh, price),
      requires: is_integer(energy_wh) and energy_wh >= 0 and is_integer(price) and price >= 0,
      expects:
        is_integer(Charging.session_amount(energy_wh, price)) and
          Charging.session_amount(energy_wh, price) >= 0,
      proof: ~LEAN"""
      obtain ⟨e, rfl⟩ : ∃ e, energy_wh = .integer e := by
        cases energy_wh <;> simp [«amount_is_non_negative:requires/2»,
          Erlang.erlang.«is_integer/1»] at requires ⊢
      obtain ⟨p, rfl⟩ : ∃ p, price = .integer p := by
        cases price <;> simp [«amount_is_non_negative:requires/2»,
          Erlang.erlang.«is_integer/1»] at requires ⊢
      simp [«amount_is_non_negative:requires/2», Erlang.erlang.«is_integer/1»] at requires
      have product : 0 ≤ e * p := Int.mul_nonneg (by omega) (by omega)
      have amount : 0 ≤ e * p / 1000 := Int.ediv_nonneg product (by decide)
      simp [«amount_is_non_negative:ensures/2»,
        Elixir.ChargingProofs.Charging.«session_amount/2»,
        Erlang.erlang.«is_integer/1», product, amount]
      """

    law more_energy_never_costs_less(e1, e2, price),
      requires:
        is_integer(e1) and is_integer(e2) and is_integer(price) and
          e1 >= 0 and e1 <= e2 and price >= 0,
      expects: Charging.session_amount(e1, price) <= Charging.session_amount(e2, price),
      proof: ~LEAN"""
      obtain ⟨a, rfl⟩ : ∃ a, e1 = .integer a := by
        cases e1 <;> simp [«more_energy_never_costs_less:requires/3»,
          Erlang.erlang.«is_integer/1»] at requires ⊢
      obtain ⟨b, rfl⟩ : ∃ b, e2 = .integer b := by
        cases e2 <;> simp [«more_energy_never_costs_less:requires/3»,
          Erlang.erlang.«is_integer/1»] at requires ⊢
      obtain ⟨p, rfl⟩ : ∃ p, price = .integer p := by
        cases price <;> simp [«more_energy_never_costs_less:requires/3»,
          Erlang.erlang.«is_integer/1»] at requires ⊢
      simp [«more_energy_never_costs_less:requires/3», Erlang.erlang.«is_integer/1»] at requires
      have hab : a ≤ b := by omega
      have hp : 0 ≤ p := by omega
      have pa : 0 ≤ a * p := Int.mul_nonneg (by omega) hp
      have pb : 0 ≤ b * p := Int.mul_nonneg (by omega) hp
      have mono : a * p / 1000 ≤ b * p / 1000 :=
        Int.ediv_le_ediv (by decide) (Int.mul_le_mul_of_nonneg_right hab hp)
      simp [«more_energy_never_costs_less:ensures/3»,
        Elixir.ChargingProofs.Charging.«session_amount/2», pa, pb, mono]
      """

    law split_keeps_every_cent(amount, fee_bps),
      requires:
        is_integer(amount) and amount >= 0 and
          is_integer(fee_bps) and fee_bps >= 0 and fee_bps <= 10_000,
      expects: split_is_exact(amount, fee_bps),
      proof: ~LEAN"""
      obtain ⟨a, rfl⟩ : ∃ a, amount = .integer a := by
        cases amount <;> simp [«split_keeps_every_cent:requires/2»,
          Erlang.erlang.«is_integer/1»] at requires ⊢
      obtain ⟨f, rfl⟩ : ∃ f, fee_bps = .integer f := by
        cases fee_bps <;> simp [«split_keeps_every_cent:requires/2»,
          Erlang.erlang.«is_integer/1»] at requires ⊢
      simp [«split_keeps_every_cent:requires/2», Erlang.erlang.«is_integer/1»] at requires
      have ha : 0 ≤ a := by omega
      have hf : f ≤ 10000 := by omega
      have product : 0 ≤ a * f := Int.mul_nonneg ha (by omega)
      -- The fee is at most 100%, so the platform never takes more than the amount.
      have bound : a * f ≤ a * 10000 := Int.mul_le_mul_of_nonneg_left hf ha
      have platform : 0 ≤ a * f / 10000 := Int.ediv_nonneg product (by decide)
      have operator : a * f / 10000 ≤ a := by omega
      simp [«split_keeps_every_cent:ensures/2», «split_is_exact/2»,
        Elixir.ChargingProofs.Charging.«split/2», product, platform, operator]
      """

    law split_platform_gets_exact_fee(amount, fee_bps),
      requires:
        is_integer(amount) and amount >= 0 and
          is_integer(fee_bps) and fee_bps >= 0 and fee_bps <= 10_000,
      expects: platform_gets_exact_fee(amount, fee_bps),
      proof: ~LEAN"""
      obtain ⟨a, rfl⟩ : ∃ a, amount = .integer a := by
        cases amount <;> simp [«split_platform_gets_exact_fee:requires/2»,
          Erlang.erlang.«is_integer/1»] at requires ⊢
      obtain ⟨f, rfl⟩ : ∃ f, fee_bps = .integer f := by
        cases fee_bps <;> simp [«split_platform_gets_exact_fee:requires/2»,
          Erlang.erlang.«is_integer/1»] at requires ⊢
      simp [«split_platform_gets_exact_fee:requires/2», Erlang.erlang.«is_integer/1»] at requires
      -- With a non-negative product, Erlang's div (truncation) is the same as rounding down.
      have product : 0 ≤ a * f := Int.mul_nonneg (by omega) (by omega)
      -- Rounding down puts the platform's share in the window of the exact fee.
      have lower : a * f / 10000 * 10000 ≤ a * f := by omega
      have upper : a * f < (a * f / 10000 + 1) * 10000 := by omega
      simp [«split_platform_gets_exact_fee:ensures/2», «platform_gets_exact_fee/2»,
        Elixir.ChargingProofs.Charging.«split/2», product, lower, upper]
      """
  end

  laws "buggy split (planted bug)" do
    law split_buggy_keeps_every_cent(amount, fee_bps),
      requires:
        is_integer(amount) and amount >= 0 and
          is_integer(fee_bps) and fee_bps >= 0 and fee_bps <= 10_000,
      expects: split_buggy_is_exact(amount, fee_bps),
      proof: ~LEAN"""
      """

    law split_buggy_platform_gets_exact_fee(amount, fee_bps),
      requires:
        is_integer(amount) and amount >= 0 and
          is_integer(fee_bps) and fee_bps >= 0 and fee_bps <= 10_000,
      expects: buggy_platform_gets_exact_fee(amount, fee_bps),
      proof: ~LEAN"""
      obtain ⟨a, rfl⟩ : ∃ a, amount = .integer a := by
        cases amount <;> simp [«split_buggy_platform_gets_exact_fee:requires/2»,
          Erlang.erlang.«is_integer/1»] at requires ⊢
      obtain ⟨f, rfl⟩ : ∃ f, fee_bps = .integer f := by
        cases fee_bps <;> simp [«split_buggy_platform_gets_exact_fee:requires/2»,
          Erlang.erlang.«is_integer/1»] at requires ⊢
      simp [«split_buggy_platform_gets_exact_fee:requires/2»,
        Erlang.erlang.«is_integer/1»] at requires
      -- split_buggy computes the platform's share exactly like split: div(amount * fee_bps, 10_000).
      -- The bug is only on the operator's side, which this law does not look at.
      have product : 0 ≤ a * f := Int.mul_nonneg (by omega) (by omega)
      have lower : a * f / 10000 * 10000 ≤ a * f := by omega
      have upper : a * f < (a * f / 10000 + 1) * 10000 := by omega
      simp [«split_buggy_platform_gets_exact_fee:ensures/2», «buggy_platform_gets_exact_fee/2»,
        «split_buggy/2», product, lower, upper]
      """
  end

  # Planted bug demo: an example test passes, but the law catches the bug.
  test "split_buggy with round numbers passes even with the bug" do
    assert split_buggy(10_000, 250) == {9_750, 250}
  end

  test "split_buggy loses a cent at a 2.5% fee (counterexample found by the agent)" do
    assert split_buggy(1_999, 250) == {1_949, 49}
  end

  defp split_is_exact(amount, fee_bps) do
    {operator, platform} = Charging.split(amount, fee_bps)
    operator + platform === amount and operator >= 0 and platform >= 0
  end

  # The platform gets the fee rounded down; the rounded cent stays with the operator.
  defp platform_gets_exact_fee(amount, fee_bps) do
    {_operator, platform} = Charging.split(amount, fee_bps)
    platform * 10_000 <= amount * fee_bps and amount * fee_bps < (platform + 1) * 10_000
  end

  # A buggy version of Charging.split/2, planted on purpose:
  # it rounds both sides separately, so a cent can be lost.
  defp split_buggy(amount, fee_bps) do
    platform = div(amount * fee_bps, 10_000)
    operator = div(amount * (10_000 - fee_bps), 10_000)
    {operator, platform}
  end

  defp split_buggy_is_exact(amount, fee_bps) do
    {operator, platform} = split_buggy(amount, fee_bps)
    operator + platform === amount and operator >= 0 and platform >= 0
  end

  defp buggy_platform_gets_exact_fee(amount, fee_bps) do
    {_operator, platform} = split_buggy(amount, fee_bps)
    platform * 10_000 <= amount * fee_bps and amount * fee_bps < (platform + 1) * 10_000
  end
end
