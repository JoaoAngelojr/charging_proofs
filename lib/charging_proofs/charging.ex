defmodule ChargingProofs.Charging do
  @moduledoc """
  Pricing of a charging session and the split between the
  charger operator and the platform fee.
  """

  @doc """
  Amount of a charging session in cents, rounded down.

  `energy_wh` is the energy in Wh and `price_cents_per_kwh` is the price in cents per kWh.
  """
  @spec session_amount(non_neg_integer(), non_neg_integer()) :: non_neg_integer()
  def session_amount(energy_wh, price_cents_per_kwh) do
    div(energy_wh * price_cents_per_kwh, 1000)
  end

  @doc """
  Splits `amount` (in cents) into `{operator, platform}`.

  `fee_bps` is the platform fee in basis points (250 = 2.5%).
  """
  @spec split(non_neg_integer(), 0..10_000) :: {non_neg_integer(), non_neg_integer()}
  def split(amount, fee_bps) do
    platform = div(amount * fee_bps, 10_000)
    {amount - platform, platform}
  end
end
