defmodule HeexClassList do
  @moduledoc """
  A `mix format` attribute formatter for `Phoenix.LiveView.HTMLFormatter` that
  splits multi-class `class` attribute strings into list form, one Tailwind
  class per string.

  ## Setup

  Add it to your `.formatter.exs`:

      [
        plugins: [Phoenix.LiveView.HTMLFormatter],
        attribute_formatters: %{class: HeexClassList}
      ]

  ## Behavior

      <div class="px-4 py-2">           # =>  <div class={["px-4", "py-2"]}>
      <div class={"px-4 py-2"}>         # =>  <div class={["px-4", "py-2"]}>
      <div class={["px-4 py-2", @x]}>   # =>  <div class={["px-4", "py-2", @x]}>
      <div class="px-4">                # =>  unchanged (already single-class)
      <div class={"px-4 " <> @size}>    # =>  unchanged (not statically splittable)

  Class order is always preserved. No reordering or canonicalization is
  performed.
  """

  @type attribute :: {String.t(), value, map()}
  @type value :: {:string, String.t(), map()} | {:expr, String.t(), map()} | nil

  @doc false
  @spec render_attribute(attribute, keyword) :: attribute
  def render_attribute({name, {:string, string, _value_meta}, attr_meta} = attr, _opts) do
    case split_tokens(string) do
      {:ok, tokens} -> {name, {:expr, list_source(tokens), attr_meta}, attr_meta}
      :no_split -> attr
    end
  end

  def render_attribute({name, {:expr, source, meta}, attr_meta} = attr, opts) do
    case rewrite_expr(source, meta, opts) do
      {:ok, new_source} -> {name, {:expr, new_source, meta}, attr_meta}
      :unchanged -> attr
    end
  end

  def render_attribute(attr, _opts), do: attr

  defp split_tokens(string) do
    case String.split(string) do
      tokens when length(tokens) >= 2 -> {:ok, tokens}
      _ -> :no_split
    end
  end

  defp list_source(tokens) do
    "[" <> Enum.map_join(tokens, ", ", &inspect/1) <> "]"
  end

  defp rewrite_expr(source, meta, opts) do
    parse_opts = [
      literal_encoder: &{:ok, {:__block__, &2, [&1]}},
      token_metadata: true,
      unescape: false,
      line: meta.line,
      column: meta.column,
      file: Keyword.get(opts, :file, "nofile")
    ]

    {quoted, comments} = Code.string_to_quoted_with_comments!(source, parse_opts)

    case quoted do
      {:__block__, _block_meta, [string]} when is_binary(string) and comments == [] ->
        case split_tokens(string) do
          {:ok, tokens} -> {:ok, list_source(tokens)}
          :no_split -> :unchanged
        end

      {:__block__, block_meta, [list]} when is_list(list) ->
        with {:ok, new_list} <- expand_list(list) do
          new_source =
            {:__block__, block_meta, [new_list]}
            |> Code.quoted_to_algebra(Keyword.merge(opts, escape: false, comments: comments))
            |> Inspect.Algebra.format(:infinity)
            |> IO.iodata_to_binary()

          {:ok, new_source}
        end

      _ ->
        :unchanged
    end
  end

  defp expand_list(list) do
    {new_list, changed?} =
      Enum.flat_map_reduce(list, false, fn
        {:__block__, elem_meta, [string]} = elem, changed? when is_binary(string) ->
          case split_tokens(string) do
            {:ok, tokens} -> {Enum.map(tokens, &{:__block__, elem_meta, [&1]}), true}
            :no_split -> {[elem], changed?}
          end

        elem, changed? ->
          {[elem], changed?}
      end)

    if changed?, do: {:ok, new_list}, else: :unchanged
  end
end
