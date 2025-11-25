defmodule ThinkiesExporterWeb.ExportHTML do
  @moduledoc """
  This module contains pages rendered by ExportController.

  See the `export_html` directory for all templates available.
  """
  use ThinkiesExporterWeb, :html

  embed_templates "export_html/*"
end
