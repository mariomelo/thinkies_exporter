defmodule ThinkiesExporter.Exporter do
  @moduledoc """
  Module responsible for exporting Thinkies data to various formats.
  """

  alias ThinkiesExporter.Thinkie

  @doc """
  Exports a list of Thinkies to JSON format.

  ## Parameters
    - thinkies: List of Thinkie structs

  ## Returns
    - {:ok, json_string} on success
    - {:error, reason} on failure

  ## Examples

      iex> thinkies = [
      ...>   Thinkie.new("Board 1", "Scenario 1", ["Insight 1", "Insight 2"]),
      ...>   Thinkie.new("Board 2", "Scenario 2", ["Insight 3"])
      ...> ]
      iex> export_to_json(thinkies)
      {:ok, json_string}
  """
  def export_to_json(thinkies) when is_list(thinkies) do
    json_data = %{
      thinkies:
        Enum.map(thinkies, fn thinkie ->
          %{
            title: thinkie.title,
            scenario: thinkie.scenario,
            insights: thinkie.insights
          }
        end),
      exported_at: DateTime.utc_now() |> DateTime.to_iso8601(),
      total_count: length(thinkies)
    }

    case Jason.encode(json_data, pretty: true) do
      {:ok, json_string} -> {:ok, json_string}
      {:error, reason} -> {:error, "Failed to encode JSON: #{inspect(reason)}"}
    end
  end

  def export_to_json(_), do: {:error, "Invalid input: expected a list of Thinkies"}
end
