defmodule ThinkiesExporterWeb.PageController do
  use ThinkiesExporterWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
