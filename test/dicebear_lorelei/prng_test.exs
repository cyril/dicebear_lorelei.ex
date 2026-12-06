defmodule DicebearLorelei.PrngTest do
  use ExUnit.Case, async: true

  alias DicebearLorelei.Prng

  # Every expected value below was produced by lib/utils/prng.js of
  # @dicebear/core 9.4.3.

  defp sequence(seed, count) do
    {values, _prng} = Enum.map_reduce(1..count, Prng.new(seed), fn _, prng -> Prng.next(prng) end)
    values
  end

  describe "new/1 and next/1" do
    @sequences [
      {"", [270_369, 67_601_921, 1_815_334_946]},
      {"a", [-2_029_969_429, 997_596_981, -360_239_907]},
      {"Felix", [-755_590_481, 902_575_550, -603_870_109]},
      {"Mia", [-698_593_456, -1_451_593_237, 262_449_992]},
      {"héllo", [956_361_407, -1_363_932_652, -786_096_113]},
      {"日本語", [1_649_828_438, 1_838_014_040, 513_776_155]}
    ]

    for {seed, expected} <- @sequences do
      test "seed #{inspect(seed)} yields the upstream sequence" do
        assert sequence(unquote(seed), 3) == unquote(expected)
      end
    end

    test "characters outside the BMP are hashed as UTF-16 surrogate pairs" do
      assert sequence("🎲", 3) == [877_575_035, -2_028_243_061, -727_085_890]
      assert sequence("a😀b", 3) == [-250_609_494, -777_143_000, -1_491_514_452]
    end

    test "only the first 1024 UTF-16 code units are hashed" do
      expected = [-1_610_412_992, -253_133_787, 852_771_315]

      assert sequence(String.duplicate("x", 1024), 3) == expected
      assert sequence(String.duplicate("x", 1025), 3) == expected
      assert sequence(String.duplicate("x", 100_000), 3) == expected
      refute sequence(String.duplicate("x", 1023), 3) == expected
    end

    test "the limit may fall between the two halves of a surrogate pair" do
      prefix = String.duplicate("😀", 511)

      assert sequence(prefix <> "a", 3) == [16_798_306, 1_657_728_836, 1_542_433_335]
      assert sequence(prefix <> "a😀", 3) == [1_225_021_653, -2_117_983_590, 2_008_975_890]
      assert sequence(prefix <> "a😀" <> "tail", 3) == sequence(prefix <> "a😀", 3)
    end

    test "states stay within the signed 32-bit range" do
      for value <- sequence("range", 1000) do
        assert value in -2_147_483_648..2_147_483_647
        assert value != 0
      end
    end
  end

  describe "integer/3" do
    test "matches upstream" do
      prng = Prng.new("Felix")

      assert {3, prng} = Prng.integer(prng, 0, 9)
      assert {72, prng} = Prng.integer(prng, 1, 100)
      assert {-101, prng} = Prng.integer(prng, -360, 360)
      assert {5, _prng} = Prng.integer(prng, 5, 5)
    end

    test "stays within the bounds" do
      Enum.reduce(1..1000, Prng.new("bounds"), fn _, prng ->
        {value, prng} = Prng.integer(prng, -3, 7)
        assert value in -3..7
        prng
      end)
    end

    # Both states are followed by 2_147_483_647, the only output that upstream
    # maps to `max + 1`.
    test "exceeds the upper bound by one for the largest output, as upstream" do
      for state <- [-697_516_825, 711_762_712] do
        assert {2_147_483_647, _prng} = Prng.next(state)
        assert {4, _prng} = Prng.integer(state, 0, 3)
      end
    end
  end

  describe "bool/2" do
    test "matches upstream" do
      prng = Prng.new("Felix")

      assert {false, prng} = Prng.bool(prng, 0)
      assert {true, prng} = Prng.bool(prng, 100)
      assert {true, _prng} = Prng.bool(prng, 50)
    end

    test "a likelihood of 0 is never true" do
      Enum.reduce(1..500, Prng.new("never"), fn _, prng ->
        assert {false, prng} = Prng.bool(prng, 0)
        prng
      end)
    end
  end

  describe "pick/3" do
    test "matches upstream and advances the generator once per call" do
      prng = Prng.new("Felix")

      assert {:b, prng} = Prng.pick(prng, {:a, :b, :c, :d}, nil)
      assert {:fallback, prng} = Prng.pick(prng, {}, :fallback)
      assert {:x, prng} = Prng.pick(prng, {:x}, nil)
      assert {-667_603_963, _prng} = Prng.next(prng)
    end

    test "returns the fallback when the index exceeds the tuple, as upstream" do
      assert {:fallback, _prng} = Prng.pick(-697_516_825, {:a, :b}, :fallback)
    end
  end

  describe "shuffle/2" do
    test "matches upstream and advances the generator once per call" do
      prng = Prng.new("Felix")

      assert {{3, 7, 6, 2, 8, 5, 4, 1}, prng} = Prng.shuffle(prng, {1, 2, 3, 4, 5, 6, 7, 8})
      assert {{}, prng} = Prng.shuffle(prng, {})
      assert {{1}, prng} = Prng.shuffle(prng, {1})
      assert {{1, 2}, prng} = Prng.shuffle(prng, {1, 2})
      assert {-888_936_129, _prng} = Prng.next(prng)
    end
  end
end
