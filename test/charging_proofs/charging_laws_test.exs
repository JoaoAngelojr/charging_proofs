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
      """

    law more_energy_never_costs_less(e1, e2, price),
      requires:
        is_integer(e1) and is_integer(e2) and is_integer(price) and
          e1 >= 0 and e1 <= e2 and price >= 0,
      expects: Charging.session_amount(e1, price) <= Charging.session_amount(e2, price),
      proof: ~LEAN"""
      """

    law split_keeps_every_cent(amount, fee_bps),
      requires:
        is_integer(amount) and amount >= 0 and
          is_integer(fee_bps) and fee_bps >= 0 and fee_bps <= 10_000,
      expects: split_is_exact(amount, fee_bps),
      proof: ~LEAN"""
      """
  end

  # Planted bug demo: an example test passes, but the law catches the bug.
  test "split_buggy with round numbers passes even with the bug" do
    assert split_buggy(10_000, 250) == {9_750, 250}
  end

  laws "buggy split (planted bug)" do
    law split_buggy_keeps_every_cent(amount, fee_bps),
      requires:
        is_integer(amount) and amount >= 0 and
          is_integer(fee_bps) and fee_bps >= 0 and fee_bps <= 10_000,
      expects: split_buggy_is_exact(amount, fee_bps),
      proof: ~LEAN"""
      """
  end

  defp split_is_exact(amount, fee_bps) do
    {operator, platform} = Charging.split(amount, fee_bps)
    operator + platform === amount and operator >= 0 and platform >= 0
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
end
