defmodule ToWeb.TaskController do
  use ToWeb, :controller
  alias To.Tasks

  def lists(conn, _params), do: render(conn, :lists, lists: Tasks.list_lists())

  def create(conn, _params) do
    case Tasks.create_task(conn.assigns.current_user, conn.body_params) do
      {:ok, task, notification} ->
        conn |> put_status(:created) |> render(:created, task: task, notification: notification)

      {:error, error} ->
        status = if error == :list_not_found, do: :not_found, else: :unprocessable_entity
        conn |> put_status(status) |> render(:error, error: error)
    end
  end
end
