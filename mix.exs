defmodule HeexClassList.MixProject do
  use Mix.Project

  @version "0.1.0"
  @source_url "https://github.com/nathanmsmith/heex_class_list"

  def project do
    [
      app: :heex_class_list,
      version: @version,
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: description(),
      package: package(),
      docs: docs(),
      name: "HeexClassList",
      source_url: @source_url
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:phoenix_live_view, "~> 1.1", only: [:dev, :test]},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false}
    ]
  end

  defp description do
    "A mix format attribute_formatter for Phoenix.LiveView.HTMLFormatter that " <>
      "splits multi-class HEEx class attributes into list form, one Tailwind " <>
      "class per string."
  end

  defp package do
    [
      licenses: ["MIT"],
      links: %{"GitHub" => @source_url}
    ]
  end

  defp docs do
    [
      main: "readme",
      extras: ["README.md"]
    ]
  end
end
