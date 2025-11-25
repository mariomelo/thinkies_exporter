defmodule ThinkiesExporterWeb.ExportController do
  use ThinkiesExporterWeb, :controller

  def index(conn, _params) do
    render(conn, :index)
  end
end
