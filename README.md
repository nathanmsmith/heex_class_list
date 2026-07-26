# HeexClassList

[![Hex.pm](https://img.shields.io/hexpm/v/heex_class_list.svg)](https://hex.pm/packages/heex_class_list)

A `mix format` [attribute formatter](https://hexdocs.pm/phoenix_live_view/Phoenix.LiveView.HTMLFormatter.html)
for `Phoenix.LiveView.HTMLFormatter` that splits multi-class Tailwind `class`
attributes in HEEx templates into list form, one class per string:

```heex
<%!-- before --%>
<div class="px-4 pb-4 pt-4 sm:px-6 sm:pb-6 sm:pt-6">

<%!-- after --%>
<div class={["px-4", "pb-4", "pt-4", "sm:px-6", "sm:pb-6", "sm:pt-6"]}>
```

Splitting classes into a list makes each class its own string, which plays
well with tools (e.g. Tailwind's own sorting/linting, editor extensions, diff
tooling) that operate on individual class strings rather than a single
whitespace-delimited blob. It also lets conditional classes
(`@flag && "some-class"`) sit naturally alongside static ones in the same
list.

## Why a formatter plugin, not a lint check

HEEx markup isn't valid Elixir syntax where it matters (attribute values,
`{}` expressions), so a lint check would have to fall back to raw-text regex
scanning of the source — which has real failure modes around attribute-name
boundaries (`class=` vs `wrapper_class=`), nested braces in dynamic values,
sigil/file boundary detection, and multiline attribute values.

`phoenix_live_view` exposes an official extension point for exactly this:
`attribute_formatters` in `.formatter.exs`. `render_attribute/2` receives the
attribute node *after* Phoenix's own HEEx formatter has already parsed it, so
this package never has to parse HEEx or HTML itself.

## Installation

Add `heex_class_list` to your `mix.exs` dependencies:

```elixir
def deps do
  [
    {:heex_class_list, "~> 0.1", only: :dev, runtime: false}
  ]
end
```

Then wire it up in `.formatter.exs`:

```elixir
[
  plugins: [Phoenix.LiveView.HTMLFormatter],
  attribute_formatters: %{class: HeexClassList}
]
```

Running `mix format` will now rewrite multi-class `class` attributes into
list form.

## Behavior

- `class="px-4 py-2"` → `class={["px-4", "py-2"]}` — static string, 2+
  whitespace-separated tokens, rewritten as a list with the original order
  preserved.
- `class={"px-4 py-2"}` → `class={["px-4", "py-2"]}` — bare string literal
  inside `{}`, same treatment.
- `class={["px-4 py-2", @extra]}` → `class={["px-4", "py-2", @extra]}` — a
  multi-class string literal nested inside an existing list gets expanded in
  place; other list entries, including dynamic ones, are left alone.
- `class="px-4"` (single class) → left untouched, either form is already
  compliant.
- Dynamic/non-literal expressions (e.g. `class={"px-4 " <> @size}`) are left
  alone — they can't be statically split.

No class reordering or canonicalization is performed — token order is always
preserved. If you also want canonical Tailwind class *ordering*, pair this
with [`canonical_tailwind`](https://hex.pm/packages/canonical_tailwind) (note:
`attribute_formatters` only accepts one module per attribute key, so the two
tools aren't composable in a single `.formatter.exs` entry — run one, then
the other, or pick one).

## License

MIT
