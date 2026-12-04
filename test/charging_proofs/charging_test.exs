defmodule ChargingProofs.ChargingTest do
  use ExUnit.Case, async: true

  alias ChargingProofs.Charging

  describe "session_amount/2" do
    test "charges energy in Wh by price per kWh, rounding down" do
      # 35.4 kWh at R$ 1.89/kWh = R$ 66.906 -> 6690 cents
      assert Charging.session_amount(35_400, 189) == 6_690
    end
  end

  describe "split/2" do
    test "splits the amount between operator and platform" do
      assert Charging.split(6_690, 250) == {6_523, 167}
    end

    test "the rounded cent stays with the operator" do
      # 1_999 * 250 / 10_000 = 49.975, so the platform gets 49 and the operator gets the rest
      assert Charging.split(1_999, 250) == {1_950, 49}
    end

    test "a fee of 0% gives everything to the operator" do
      assert Charging.split(1_999, 0) == {1_999, 0}
    end

    test "a fee of 100% gives everything to the platform" do
      assert Charging.split(1_999, 10_000) == {0, 1_999}
    end
  end
end
