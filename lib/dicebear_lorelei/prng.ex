defmodule DicebearLorelei.Prng do
  @moduledoc false

  # Port of the xorshift32 generator of @dicebear/core (lib/utils/prng.js).
  # The state is a signed 32-bit integer, as in JavaScript.

  import Bitwise

  @int32_min -2_147_483_648
  @int32_range 4_294_967_295
  @max_seed_length 1024

  @opaque t :: integer()

  @doc """
  Seeds a generator from a UTF-8 string.

  Like upstream, the seed is read as UTF-16 code units and only the first
  #{@max_seed_length} of them are used, which bounds the work done for a seed
  of any size.
  """
  @spec new(String.t()) :: t()
  def new(seed) when is_binary(seed) do
    case hash(seed, 0, @max_seed_length) do
      0 -> 1
      hash -> hash
    end
  end

  @spec next(t()) :: {integer(), t()}
  def next(state) do
    state = xorshift(state)
    {state, state}
  end

  @spec bool(t(), integer()) :: {boolean(), t()}
  def bool(state, likelihood) do
    {value, state} = integer(state, 1, 100)
    {value <= likelihood, state}
  end

  # Same float arithmetic as upstream, so that results match bit for bit. As
  # upstream, the result is `max + 1` for the single state 2_147_483_647.
  @spec integer(t(), integer(), integer()) :: {integer(), t()}
  def integer(state, min, max) do
    {raw, state} = next(state)
    {floor((raw - @int32_min) / @int32_range * (max + 1 - min) + min), state}
  end

  @doc """
  Picks an element of `tuple`, or `fallback` when there is none to pick.
  """
  @spec pick(t(), tuple(), term()) :: {term(), t()}
  def pick(state, {}, fallback) do
    {_raw, state} = next(state)
    {fallback, state}
  end

  def pick(state, tuple, fallback) do
    case integer(state, 0, tuple_size(tuple) - 1) do
      {index, state} when index < tuple_size(tuple) -> {elem(tuple, index), state}
      {_index, state} -> {fallback, state}
    end
  end

  @doc """
  Shuffles `tuple` (Fisher-Yates), advancing the generator by one step only.
  """
  @spec shuffle(t(), tuple()) :: {tuple(), t()}
  def shuffle(state, tuple) do
    {raw, state} = next(state)

    {shuffled, _internal} =
      Enum.reduce((tuple_size(tuple) - 1)..1//-1, {tuple, new(Integer.to_string(raw))}, fn
        i, {acc, internal} ->
          {j, internal} = integer(internal, 0, i)
          {acc |> put_elem(i, elem(acc, j)) |> put_elem(j, elem(acc, i)), internal}
      end)

    {shuffled, state}
  end

  # -- seed hashing --------------------------------------------------------

  defp hash(<<code_point::utf8, rest::binary>>, hash, left) when left > 0 do
    if code_point < 0x10000 do
      hash(rest, mix(hash, code_point), left - 1)
    else
      # Outside the Basic Multilingual Plane: a surrogate pair in UTF-16.
      offset = code_point - 0x10000
      hash = mix(hash, 0xD800 + (offset >>> 10))

      if left > 1 do
        hash(rest, mix(hash, 0xDC00 + (offset &&& 0x3FF)), left - 2)
      else
        hash
      end
    end
  end

  defp hash(_rest, hash, _left), do: hash

  defp mix(hash, code_unit) do
    ((hash <<< 5) - hash + code_unit) |> to_int32() |> xorshift()
  end

  # -- xorshift32 ----------------------------------------------------------

  defp xorshift(value) do
    value = bxor(value, value <<< 13) |> to_int32()
    value = bxor(value, value >>> 17)
    bxor(value, value <<< 5) |> to_int32()
  end

  defp to_int32(value) do
    <<int32::signed-32>> = <<value::32>>
    int32
  end
end
