defmodule ThinkiesExporter.Thinkie do
  @moduledoc """
  Represents a Thinkie board with its scenario and insights.
  """

  @enforce_keys [:title, :scenario, :insights]
  defstruct [:title, :scenario, :insights]

  @type t :: %__MODULE__{
          title: String.t(),
          scenario: String.t(),
          insights: list(String.t())
        }

  @doc """
  Creates a new Thinkie struct.

  ## Parameters
    - title: The board title
    - scenario: The scenario text content
    - insights: List of insight strings

  ## Examples

      iex> Thinkie.new("My Board", "This is the scenario", ["Insight 1", "Insight 2"])
      %Thinkie{title: "My Board", scenario: "This is the scenario", insights: ["Insight 1", "Insight 2"]}
  """
  def new(title, scenario, insights) do
    %__MODULE__{
      title: title,
      scenario: scenario,
      insights: insights
    }
  end
end
