defmodule ThinkiesExporterWeb.ExportLive do
  use ThinkiesExporterWeb, :live_view

  alias ThinkiesExporter.{MiroApi, Thinkie, Exporter}
  alias ThinkiesExporterWeb.BoardContentModal

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:access_token, "")
     |> assign(:space_id, "")
     |> assign(:boards, [])
     |> assign(:loading, false)
     |> assign(:error, nil)
     |> assign(:selected_boards, MapSet.new())
     |> assign(:select_all, false)
     |> assign(:modal_open, false)
     |> assign(:modal_loading, false)
     |> assign(:modal_board_name, "")
     |> assign(:modal_scenario, nil)
     |> assign(:modal_insights, [])
     |> assign(:modal_error, nil)
     |> assign(:exporting, false)}
  end

  @impl true
  def handle_event("update_form", %{"access_token" => token, "space_id" => space_id}, socket) do
    {:noreply,
     socket
     |> assign(:access_token, token)
     |> assign(:space_id, space_id)}
  end

  @impl true
  def handle_event("list_boards", _params, socket) do
    send(self(), :fetch_boards)

    {:noreply,
     socket
     |> assign(:loading, true)
     |> assign(:error, nil)
     |> assign(:boards, [])
     |> assign(:selected_boards, MapSet.new())
     |> assign(:select_all, false)}
  end

  @impl true
  def handle_event("toggle_select_all", _params, socket) do
    select_all = not socket.assigns.select_all

    selected_boards =
      if select_all do
        socket.assigns.boards
        |> Enum.with_index()
        |> Enum.map(fn {_board, idx} -> idx end)
        |> MapSet.new()
      else
        MapSet.new()
      end

    {:noreply,
     socket
     |> assign(:select_all, select_all)
     |> assign(:selected_boards, selected_boards)}
  end

  @impl true
  def handle_event("toggle_board", %{"index" => index}, socket) do
    index = String.to_integer(index)
    selected_boards = socket.assigns.selected_boards

    selected_boards =
      if MapSet.member?(selected_boards, index) do
        MapSet.delete(selected_boards, index)
      else
        MapSet.put(selected_boards, index)
      end

    select_all = MapSet.size(selected_boards) == length(socket.assigns.boards)

    {:noreply,
     socket
     |> assign(:selected_boards, selected_boards)
     |> assign(:select_all, select_all)}
  end

  @impl true
  def handle_event("view_content", %{"board_id" => board_id, "board_name" => board_name}, socket) do
    send(self(), {:fetch_board_content, board_id})

    {:noreply,
     socket
     |> assign(:modal_open, true)
     |> assign(:modal_loading, true)
     |> assign(:modal_board_name, board_name)
     |> assign(:modal_scenario, nil)
     |> assign(:modal_insights, [])
     |> assign(:modal_error, nil)}
  end

  @impl true
  def handle_event("close_modal", _params, socket) do
    {:noreply, assign(socket, :modal_open, false)}
  end

  @impl true
  def handle_event("export_selected", _params, socket) do
    selected_indices = MapSet.to_list(socket.assigns.selected_boards)
    selected_boards = Enum.map(selected_indices, fn index -> Enum.at(socket.assigns.boards, index) end)

    if length(selected_boards) == 0 do
      {:noreply, socket}
    else
      send(self(), {:export_boards, selected_boards, :json})
      {:noreply, assign(socket, :exporting, true)}
    end
  end

  @impl true
  def handle_event("export_selected_csv", _params, socket) do
    selected_indices = MapSet.to_list(socket.assigns.selected_boards)
    selected_boards = Enum.map(selected_indices, fn index -> Enum.at(socket.assigns.boards, index) end)

    if length(selected_boards) == 0 do
      {:noreply, socket}
    else
      send(self(), {:export_boards, selected_boards, :csv})
      {:noreply, assign(socket, :exporting, true)}
    end
  end

  @impl true
  def handle_info(:fetch_boards, socket) do
    case MiroApi.get_boards_on_space(socket.assigns.access_token, socket.assigns.space_id) do
      {:ok, boards} ->
        {:noreply,
         socket
         |> assign(:loading, false)
         |> assign(:boards, boards)}

      {:error, reason} ->
        {:noreply,
         socket
         |> assign(:loading, false)
         |> assign(:error, "Failed to fetch boards: #{inspect(reason)}")}
    end
  end

  @impl true
  def handle_info({:fetch_board_content, board_id}, socket) do
    access_token = socket.assigns.access_token

    with {:ok, scenario} <- MiroApi.get_scenario(access_token, board_id),
         {:ok, insights} <- MiroApi.get_brainstorm_ideas(access_token, board_id) do
      {:noreply,
       socket
       |> assign(:modal_loading, false)
       |> assign(:modal_scenario, scenario)
       |> assign(:modal_insights, insights)}
    else
      {:error, reason} ->
        {:noreply,
         socket
         |> assign(:modal_loading, false)
         |> assign(:modal_error, "Failed to load content: #{inspect(reason)}")}
    end
  end

  @impl true
  def handle_info({:export_boards, boards, format}, socket) do
    access_token = socket.assigns.access_token

    thinkies_tasks =
      boards
      |> Enum.map(fn board ->
        Task.async(fn ->
          with {:ok, scenario} <- MiroApi.get_scenario(access_token, board.id),
               {:ok, insights} <- MiroApi.get_brainstorm_ideas(access_token, board.id) do
            {:ok, Thinkie.new(board.name, scenario, insights)}
          else
            {:error, reason} -> {:error, {board.name, reason}}
          end
        end)
      end)

    results = Enum.map(thinkies_tasks, &Task.await(&1, 30_000))

    errors = Enum.filter(results, &match?({:error, _}, &1))

    if length(errors) > 0 do
      error_msg = "Failed to fetch some boards: #{inspect(errors)}"

      {:noreply,
       socket
       |> assign(:exporting, false)
       |> assign(:error, error_msg)}
    else
      thinkies = Enum.map(results, fn {:ok, thinkie} -> thinkie end)

      case format do
        :json ->
          case Exporter.export_to_json(thinkies) do
            {:ok, json_string} ->
              {:noreply,
               socket
               |> assign(:exporting, false)
               |> push_event("download_json", %{
                 filename: "thinkies_export_#{DateTime.utc_now() |> DateTime.to_unix()}.json",
                 content: json_string
               })}

            {:error, reason} ->
              {:noreply,
               socket
               |> assign(:exporting, false)
               |> assign(:error, "Failed to export: #{inspect(reason)}")}
          end

        :csv ->
          case Exporter.export_to_csv(thinkies) do
            {:ok, csv_string} ->
              {:noreply,
               socket
               |> assign(:exporting, false)
               |> push_event("download_csv", %{
                 filename: "thinkies_export_#{DateTime.utc_now() |> DateTime.to_unix()}.csv",
                 content: csv_string
               })}

            {:error, reason} ->
              {:noreply,
               socket
               |> assign(:exporting, false)
               |> assign(:error, "Failed to export: #{inspect(reason)}")}
          end
      end
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div phx-hook="DownloadJSON" id="json-download-hook" style="display: none;"></div>
    <div phx-hook="DownloadCSV" id="csv-download-hook" style="display: none;"></div>
    <div class="min-h-screen p-4" data-theme="silk">
      <div class="max-w-6xl mx-auto">
        <div class="card bg-base-100 shadow-xl mb-6">
          <div class="card-body">
            <h2 class="card-title text-2xl mb-4">Thinkies Exporter</h2>

            <form phx-change="update_form" phx-submit="list_boards">
              <div class="form-control w-full mb-4">
                <label class="label">
                  <span class="label-text">Access Token</span>
                </label>
                <input
                  type="text"
                  placeholder="Enter your access token"
                  class="input input-bordered w-full"
                  name="access_token"
                  value={@access_token}
                />
              </div>

              <div class="form-control w-full mb-6">
                <label class="label">
                  <span class="label-text">Space ID</span>
                </label>
                <input
                  type="text"
                  placeholder="Enter your space ID"
                  class="input input-bordered w-full"
                  name="space_id"
                  value={@space_id}
                />
              </div>

              <div class="flex gap-2">
                <button
                  type="submit"
                  class="btn btn-primary flex-1"
                  disabled={@loading || @access_token == "" || @space_id == ""}
                >
                  <%= if @loading do %>
                    <span class="loading loading-spinner"></span>
                    Loading...
                  <% else %>
                    List Boards
                  <% end %>
                </button>
              </div>

              <div class="flex gap-2 mt-2">
                <button
                  type="button"
                  class="btn btn-secondary flex-1"
                  phx-click="export_selected"
                  disabled={@exporting || MapSet.size(@selected_boards) == 0}
                >
                  <%= if @exporting do %>
                    <span class="loading loading-spinner"></span>
                    Exporting...
                  <% else %>
                    Export as JSON
                  <% end %>
                </button>
                <button
                  type="button"
                  class="btn btn-accent flex-1"
                  phx-click="export_selected_csv"
                  disabled={@exporting || MapSet.size(@selected_boards) == 0}
                >
                  <%= if @exporting do %>
                    <span class="loading loading-spinner"></span>
                    Exporting...
                  <% else %>
                    Export as CSV
                  <% end %>
                </button>
              </div>
            </form>

            <%= if @error do %>
              <div class="alert alert-error mt-4">
                <svg
                  xmlns="http://www.w3.org/2000/svg"
                  class="h-6 w-6 shrink-0 stroke-current"
                  fill="none"
                  viewBox="0 0 24 24"
                >
                  <path
                    stroke-linecap="round"
                    stroke-linejoin="round"
                    stroke-width="2"
                    d="M10 14l2-2m0 0l2-2m-2 2l-2-2m2 2l2 2m7-2a9 9 0 11-18 0 9 9 0 0118 0z"
                  />
                </svg>
                <span><%= @error %></span>
              </div>
            <% end %>
          </div>
        </div>

        <%= if @loading do %>
          <div class="flex justify-center items-center p-12">
            <span class="loading loading-spinner loading-lg"></span>
          </div>
        <% end %>

        <%= if length(@boards) > 0 do %>
          <div class="card bg-base-100 shadow-xl">
            <div class="card-body">
              <h3 class="card-title mb-4">Boards</h3>
              <div class="overflow-x-auto">
                <table class="table">
                  <thead>
                    <tr>
                      <th>
                        <label>
                          <input
                            type="checkbox"
                            class="checkbox"
                            checked={@select_all}
                            phx-click="toggle_select_all"
                          />
                        </label>
                      </th>
                      <th>Board</th>
                      <th>Modified At</th>
                      <th></th>
                    </tr>
                  </thead>
                  <tbody>
                    <%= for {board, index} <- Enum.with_index(@boards) do %>
                      <tr>
                        <th>
                          <label>
                            <input
                              type="checkbox"
                              class="checkbox"
                              checked={MapSet.member?(@selected_boards, index)}
                              phx-click="toggle_board"
                              phx-value-index={index}
                            />
                          </label>
                        </th>
                        <td>
                          <div class="flex items-center gap-3">
                            <div class="avatar">
                              <div class="mask mask-squircle h-12 w-12">
                                <%= if board.picture do %>
                                  <img src={board.picture} alt={board.name} />
                                <% else %>
                                  <div class="bg-base-300 w-full h-full flex items-center justify-center">
                                    <span class="text-xs">No image</span>
                                  </div>
                                <% end %>
                              </div>
                            </div>
                            <div>
                              <div class="font-bold"><%= board.name %></div>
                            </div>
                          </div>
                        </td>
                        <td>
                          <%= if board.modifiedAt do %>
                            <span class="badge badge-ghost badge-sm"><%= format_date(board.modifiedAt) %></span>
                          <% else %>
                            <span class="text-sm opacity-50">Unknown</span>
                          <% end %>
                        </td>
                        <th>
                          <button
                            class="btn btn-ghost btn-xs"
                            phx-click="view_content"
                            phx-value-board_id={board.id}
                            phx-value-board_name={board.name}
                          >
                            View Content
                          </button>
                        </th>
                      </tr>
                    <% end %>
                  </tbody>
                </table>
              </div>
            </div>
          </div>
        <% end %>

        <BoardContentModal.board_content_modal
          id="board-content-modal"
          show={@modal_open}
          board_name={@modal_board_name}
          scenario={@modal_scenario}
          insights={@modal_insights}
          loading={@modal_loading}
          error={@modal_error}
          on_close="close_modal"
        />
      </div>
    </div>
    """
  end

  defp format_date(date_string) when is_binary(date_string) do
    case DateTime.from_iso8601(date_string) do
      {:ok, datetime, _offset} ->
        Calendar.strftime(datetime, "%Y-%m-%d %H:%M")

      _ ->
        date_string
    end
  end

  defp format_date(_), do: "Unknown"
end
