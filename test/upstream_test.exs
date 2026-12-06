defmodule DicebearLorelei.UpstreamTest do
  use ExUnit.Case, async: true

  # Byte-for-byte comparison with the JavaScript packages. The fixtures hold
  # digests of what upstream renders; see scripts/generate_fixtures.mjs.

  @external_resource fixtures = Path.join(__DIR__, "fixtures/upstream.terms")
  {cases, _binding} = Code.eval_file(fixtures)
  @cases cases

  defp md5(text), do: text |> :erlang.md5() |> Base.encode16(case: :lower)

  test "the fixtures cover every option and every variant" do
    options = Enum.flat_map(@cases, fn {_seed, opts, _svg, _uri} -> opts end)

    assert options |> Keyword.keys() |> Enum.uniq() |> Enum.sort() ==
             DicebearLorelei.Options.defaults() |> Map.keys() |> Enum.sort()

    for {key, variants} <- DicebearLorelei.Options.defaults(),
        is_tuple(variants) and variants != {} and is_atom(elem(variants, 0)) do
      assert options |> Keyword.get_values(key) |> List.flatten() |> Enum.uniq() |> Enum.sort() ==
               variants |> Tuple.to_list() |> Enum.sort()
    end
  end

  test "svg/2 and data_uri/2 render exactly what upstream renders" do
    for {seed, opts, svg_md5, uri_md5} <- @cases do
      assert md5(DicebearLorelei.svg(seed, opts)) == svg_md5,
             "SVG differs for #{inspect(seed, printable_limit: 40)} #{inspect(opts)}"

      assert md5(DicebearLorelei.data_uri(seed, opts)) == uri_md5,
             "data URI differs for #{inspect(seed, printable_limit: 40)} #{inspect(opts)}"
    end
  end
end
