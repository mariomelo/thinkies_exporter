defmodule ThinkiesExporter.Exporter do
  @moduledoc """
  Module responsible for exporting Thinkies data to various formats.
  """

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

  @doc """
  Exports a list of Thinkies to CSV format.

  ## Parameters
    - thinkies: List of Thinkie structs

  ## Returns
    - {:ok, csv_string} on success
    - {:error, reason} on failure

  ## Examples

      iex> thinkies = [
      ...>   Thinkie.new("Board 1", "Scenario 1", ["Insight 1", "Insight 2"]),
      ...>   Thinkie.new("Board 2", "Scenario 2", ["Insight 3"])
      ...> ]
      iex> export_to_csv(thinkies)
      {:ok, csv_string}
  """
  def export_to_csv(thinkies) when is_list(thinkies) do
    header = "Board Title,Scenario,Insights\n"

    rows =
      thinkies
      |> Enum.map(fn thinkie ->
        # Join insights with semicolons and escape quotes
        insights_str =
          thinkie.insights
          |> Enum.join("; ")
          |> escape_csv_field()

        title = escape_csv_field(thinkie.title)
        scenario = escape_csv_field(thinkie.scenario)

        "#{title},#{scenario},#{insights_str}"
      end)
      |> Enum.join("\n")

    csv_string = header <> rows

    {:ok, csv_string}
  end

  def export_to_csv(_), do: {:error, "Invalid input: expected a list of Thinkies"}

  # Private helper to escape CSV fields
  defp escape_csv_field(field) when is_binary(field) do
    # If field contains comma, newline, or quote, wrap it in quotes and escape internal quotes
    if String.contains?(field, [",", "\n", "\""]) do
      escaped = String.replace(field, "\"", "\"\"")
      "\"#{escaped}\""
    else
      field
    end
  end

  defp escape_csv_field(nil), do: ""
  defp escape_csv_field(field), do: to_string(field)
end
