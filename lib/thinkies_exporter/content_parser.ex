defmodule ThinkiesExporter.ContentParser do
  @moduledoc """
  Module for parsing and cleaning content from various sources.
  """

  @doc """
  Strips HTML tags from a string and returns plain text.

  ## Parameters
    - html_content: String containing HTML markup

  ## Examples

      iex> ContentParser.strip_html("<p>Hello <strong>world</strong>!</p>")
      "Hello world!"

      iex> ContentParser.strip_html("<div><p>Line 1</p><p>Line 2</p></div>")
      "Line 1Line 2"

      iex> ContentParser.strip_html(nil)
      ""
  """
  def strip_html(nil), do: ""
  def strip_html(""), do: ""

  def strip_html(html_content) when is_binary(html_content) do
    html_content
    |> String.replace(~r/<br\s*\/?>/, "\n")
    |> String.replace(~r/<\/p>/, "\n")
    |> String.replace(~r/<\/div>/, "\n")
    |> String.replace(~r/<[^>]+>/, "")
    |> decode_html_entities()
    |> remove_unicode_whitespace()
    |> String.trim()
  end

  defp decode_html_entities(text) do
    text
    |> String.replace("&nbsp;", " ")
    |> String.replace("&amp;", "&")
    |> String.replace("&lt;", "<")
    |> String.replace("&gt;", ">")
    |> String.replace("&quot;", "\"")
    |> String.replace("&#39;", "'")
    |> String.replace("&apos;", "'")
  end

  defp remove_unicode_whitespace(text) do
    text
    # Non-breaking space (U+00A0)
    |> String.replace("\u00A0", " ")
    # Zero-width space (U+200B)
    |> String.replace("\u200B", "")
    # Zero-width non-joiner (U+200C)
    |> String.replace("\u200C", "")
    # Zero-width joiner (U+200D)
    |> String.replace("\u200D", "")
    # Thin space (U+2009)
    |> String.replace("\u2009", " ")
    # Hair space (U+200A)
    |> String.replace("\u200A", " ")
    # En space (U+2002)
    |> String.replace("\u2002", " ")
    # Em space (U+2003)
    |> String.replace("\u2003", " ")
  end
end
