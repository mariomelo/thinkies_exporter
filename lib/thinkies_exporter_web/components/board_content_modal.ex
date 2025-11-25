defmodule ThinkiesExporterWeb.BoardContentModal do
  use Phoenix.Component

  attr :id, :string, required: true
  attr :show, :boolean, default: false
  attr :board_name, :string, default: ""
  attr :scenario, :string, default: nil
  attr :insights, :list, default: []
  attr :loading, :boolean, default: false
  attr :error, :string, default: nil
  attr :on_close, :string, required: true

  def board_content_modal(assigns) do
    ~H"""
    <dialog id={@id} class={"modal #{if @show, do: "modal-open", else: ""}"}>
      <div class="modal-box max-w-4xl">
        <form method="dialog">
          <button
            phx-click={@on_close}
            class="btn btn-sm btn-circle btn-ghost absolute right-2 top-2"
          >
            ✕
          </button>
        </form>

        <h3 class="font-bold text-lg mb-4"><%= @board_name %></h3>

        <%= if @loading do %>
          <div class="flex justify-center items-center p-12">
            <span class="loading loading-spinner loading-lg"></span>
          </div>
        <% else %>
          <%= if @error do %>
            <div class="alert alert-error mb-4">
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
          <% else %>
            <div class="space-y-6">
              <%= if @scenario do %>
                <div>
                  <h4 class="font-semibold text-base mb-2">Scenario</h4>
                  <div class="bg-base-200 p-4 rounded-lg">
                    <p class="whitespace-pre-wrap text-sm"><%= @scenario %></p>
                  </div>
                </div>
              <% end %>

              <%= if length(@insights) > 0 do %>
                <div>
                  <h4 class="font-semibold text-base mb-2">Insights</h4>
                  <div class="space-y-2">
                    <%= for insight <- @insights do %>
                      <div class="bg-base-200 p-3 rounded-lg">
                        <p class="text-sm"><%= insight %></p>
                      </div>
                    <% end %>
                  </div>
                </div>
              <% end %>
            </div>
          <% end %>
        <% end %>
      </div>
      <form method="dialog" class="modal-backdrop">
        <button phx-click={@on_close}>close</button>
      </form>
    </dialog>
    """
  end
end
