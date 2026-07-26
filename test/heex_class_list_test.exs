defmodule HeexClassListTest do
  use ExUnit.Case, async: true

  describe "render_attribute/2 with a :string value" do
    test "splits a multi-class static string into an expr list" do
      attr = {"class", {:string, "px-4 py-2", %{delimiter: ?"}}, %{line: 1, column: 6}}

      assert HeexClassList.render_attribute(attr, []) ==
               {"class", {:expr, ~s(["px-4", "py-2"]), %{line: 1, column: 6}},
                %{
                  line: 1,
                  column: 6
                }}
    end

    test "leaves a single-class static string untouched" do
      attr = {"class", {:string, "px-4", %{delimiter: ?"}}, %{line: 1, column: 6}}

      assert HeexClassList.render_attribute(attr, []) == attr
    end
  end

  describe "render_attribute/2 with an :expr value" do
    test "splits a bare multi-class string literal into a list" do
      attr = {"class", {:expr, ~s("px-4 py-2"), %{line: 1, column: 8}}, %{line: 1, column: 6}}

      assert HeexClassList.render_attribute(attr, []) ==
               {"class", {:expr, ~s(["px-4", "py-2"]), %{line: 1, column: 8}},
                %{
                  line: 1,
                  column: 6
                }}
    end

    test "leaves a bare single-class string literal untouched" do
      attr = {"class", {:expr, ~s("px-4"), %{line: 1, column: 8}}, %{line: 1, column: 6}}

      assert HeexClassList.render_attribute(attr, []) == attr
    end

    test "expands a multi-class string literal nested in an existing list, leaving other entries alone" do
      attr =
        {"class", {:expr, ~s(["px-4 py-2", @extra]), %{line: 1, column: 8}},
         %{line: 1, column: 6}}

      assert HeexClassList.render_attribute(attr, []) ==
               {"class", {:expr, ~s(["px-4", "py-2", @extra]), %{line: 1, column: 8}},
                %{
                  line: 1,
                  column: 6
                }}
    end

    test "leaves a non-literal (dynamic) expression untouched" do
      attr =
        {"class", {:expr, ~s("px-4 " <> @size), %{line: 1, column: 8}}, %{line: 1, column: 6}}

      assert HeexClassList.render_attribute(attr, []) == attr
    end

    test "leaves a list with only already-single-class or dynamic entries untouched" do
      attr =
        {"class", {:expr, ~s(["px-4", @extra]), %{line: 1, column: 8}}, %{line: 1, column: 6}}

      assert HeexClassList.render_attribute(attr, []) == attr
    end
  end

  describe "render_attribute/2 with any other attribute shape" do
    test "passes it through unchanged" do
      attr = {"id", nil, %{line: 1, column: 6}}

      assert HeexClassList.render_attribute(attr, []) == attr
    end
  end

  describe "integration with Phoenix.LiveView.HTMLFormatter" do
    test "rewrites class attributes when run through the real formatter" do
      input = """
      <div class="px-4 py-2 sm:px-6" id="card">
        <span class={"flex items-center"}>{@name}</span>
        <p class={["text-sm text-gray-500", @highlight && "font-bold"]}>{@bio}</p>
        <i class="sr-only"></i>
      </div>
      """

      expected = """
      <div class={["px-4", "py-2", "sm:px-6"]} id="card">
        <span class={["flex", "items-center"]}>{@name}</span>
        <p class={["text-sm", "text-gray-500", @highlight && "font-bold"]}>{@bio}</p>
        <i class="sr-only"></i>
      </div>
      """

      formatted =
        input
        |> Phoenix.LiveView.HTMLFormatter.format(attribute_formatters: %{class: HeexClassList})
        |> IO.iodata_to_binary()

      assert formatted == expected
    end
  end
end
