defmodule ThinkiesExporter.MiroApi do
  @moduledoc """
  Integration module for Miro API operations.
  """

  alias ThinkiesExporter.ContentParser

  @base_url "https://api.miro.com/v2"

  @doc """
  Fetches all boards from a specific project/space.

  Returns a list of maps containing:
  - name: Board name
  - picture: Image URL from picture.imageURL
  - modifiedAt: Last modification timestamp

  ## Parameters
    - access_token: Miro API access token
    - space_id: Project ID to filter boards

  ## Examples

      iex> get_boards_on_space("token123", "project456")
      {:ok, [
        %{name: "Board 1", picture: "https://...", modifiedAt: "2024-01-01T00:00:00Z"},
        %{name: "Board 2", picture: "https://...", modifiedAt: "2024-01-02T00:00:00Z"}
      ]}

      iex> get_boards_on_space("invalid", "invalid")
      {:error, reason}
  """
  def get_boards_on_space(access_token, space_id) do
    url = "#{@base_url}/boards?project_id=#{space_id}&limit=50"

    headers = [
      {"Authorization", "Bearer #{access_token}"},
      {"Accept", "application/json"}
    ]

    case Req.get(url, headers: headers) do
      {:ok, %{status: 200, body: body}} ->
        boards =
          body
          |> Map.get("data", [])
          |> Enum.map(fn board ->
            %{
              id: Map.get(board, "id"),
              name: Map.get(board, "name"),
              picture: get_in(board, ["picture", "imageURL"]),
              modifiedAt: Map.get(board, "modifiedAt")
            }
          end)

        {:ok, boards}

      {:ok, %{status: status, body: body}} ->
        {:error, "API returned status #{status}: #{inspect(body)}"}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc """
  Fetches the scenario (longest text content) from a specific board.

  Returns the longest data.content field from text items on the board.

  ## Parameters
    - access_token: Miro API access token
    - board_id: Board ID to fetch items from

  ## Examples

      iex> get_scenario("token123", "board456")
      {:ok, "This is the longest text content..."}

      iex> get_scenario("invalid", "invalid")
      {:error, reason}
  """
  def get_scenario(access_token, board_id) do
    url = "#{@base_url}/boards/#{board_id}/items?limit=50&type=text"

    headers = [
      {"Authorization", "Bearer #{access_token}"},
      {"Accept", "application/json"}
    ]

    case Req.get(url, headers: headers) do
      {:ok, %{status: 200, body: body}} ->
        longest_content =
          body
          |> Map.get("data", [])
          |> Enum.map(fn item -> get_in(item, ["data", "content"]) end)
          |> Enum.filter(fn content -> is_binary(content) && String.length(content) > 0 end)
          |> Enum.max_by(&String.length/1, fn -> nil end)

        case longest_content do
          nil -> {:error, "No text content found on board"}
          content -> {:ok, ContentParser.strip_html(content)}
        end

      {:ok, %{status: status, body: body}} ->
        {:error, "API returned status #{status}: #{inspect(body)}"}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc """
  Fetches all sticky notes with content from a specific board.

  Returns a list of cleaned text content from sticky notes, excluding empty or whitespace-only notes.

  ## Parameters
    - access_token: Miro API access token
    - board_id: Board ID to fetch sticky notes from

  ## Examples

      iex> get_sticky_notes("token123", "board456")
      {:ok, ["Note 1 content", "Note 2 content", "Note 3 content"]}

      iex> get_sticky_notes("invalid", "invalid")
      {:error, reason}
  """
  def get_sticky_notes(access_token, board_id) do
    url = "#{@base_url}/boards/#{board_id}/items?limit=50&type=sticky_note"

    headers = [
      {"Authorization", "Bearer #{access_token}"},
      {"Accept", "application/json"}
    ]

    case Req.get(url, headers: headers) do
      {:ok, %{status: 200, body: body}} ->
        sticky_notes =
          body
          |> Map.get("data", [])
          |> Enum.map(fn item -> get_in(item, ["data", "content"]) end)
          |> Enum.map(&ContentParser.strip_html/1)
          |> Enum.filter(fn content ->
            is_binary(content) && String.trim(content) != ""
          end)

        {:ok, sticky_notes}

      {:ok, %{status: status, body: body}} ->
        {:error, "API returned status #{status}: #{inspect(body)}"}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc """
  Fetches all sticky notes from the Brainstorm frame on a specific board.

  Returns a list of cleaned text content from sticky notes within the Brainstorm frame,
  excluding empty or whitespace-only notes.

  ## Parameters
    - access_token: Miro API access token
    - board_id: Board ID to fetch brainstorm ideas from

  ## Examples

      iex> get_brainstorm_ideas("token123", "board456")
      {:ok, ["Idea 1", "Idea 2", "Idea 3"]}

      iex> get_brainstorm_ideas("invalid", "invalid")
      {:error, reason}
  """
  def get_brainstorm_ideas(access_token, board_id) do
    case get_brainstorm_frame(access_token, board_id) do
      {:ok, frame_id} ->
        url = "#{@base_url}/boards/#{board_id}/items?limit=50&type=sticky_note"

        headers = [
          {"Authorization", "Bearer #{access_token}"},
          {"Accept", "application/json"}
        ]

        case Req.get(url, headers: headers) do
          {:ok, %{status: 200, body: body}} ->
            ideas =
              body
              |> Map.get("data", [])
              |> Enum.filter(fn item ->
                get_in(item, ["parent", "id"]) == frame_id
              end)
              |> Enum.map(fn item -> get_in(item, ["data", "content"]) end)
              |> Enum.map(&ContentParser.strip_html/1)
              |> Enum.filter(fn content ->
                is_binary(content) && String.trim(content) != ""
              end)

            {:ok, ideas}

          {:ok, %{status: status, body: body}} ->
            {:error, "API returned status #{status}: #{inspect(body)}"}

          {:error, reason} ->
            {:error, reason}
        end

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp get_brainstorm_frame(access_token, board_id) do
    url = "#{@base_url}/boards/#{board_id}/items?limit=50&type=frame"

    headers = [
      {"Authorization", "Bearer #{access_token}"},
      {"Accept", "application/json"}
    ]

    case Req.get(url, headers: headers) do
      {:ok, %{status: 200, body: body}} ->
        frame =
          body
          |> Map.get("data", [])
          |> Enum.find(fn item ->
            title = get_in(item, ["data", "title"])
            is_binary(title) && String.downcase(String.trim(title)) == "brainstorm"
          end)

        case frame do
          nil -> {:error, "Brainstorm frame not found"}
          frame -> {:ok, Map.get(frame, "id")}
        end

      {:ok, %{status: status, body: body}} ->
        {:error, "API returned status #{status}: #{inspect(body)}"}

      {:error, reason} ->
        {:error, reason}
    end
  end
end
