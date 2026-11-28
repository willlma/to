defmodule ToWeb.TaskJSON do
  def lists(%{lists: lists}), do: %{lists: Enum.map(lists, &Map.take(&1, [:id, :name]))}

  def created(%{task: task, notification: notification}) do
    %{
      task: Map.take(task, [:id, :list_id, :title]),
      warning: if(notification != :ok, do: "Task saved, but the assignee could not be notified.")
    }
  end

  def error(%{error: %Ecto.Changeset{} = changeset}) do
    fields =
      Ecto.Changeset.traverse_errors(changeset, fn {message, options} ->
        Enum.reduce(options, message, fn {key, value}, text ->
          String.replace(text, "%{#{key}}", to_string(value))
        end)
      end)

    %{error: "Task was not saved.", fields: fields}
  end

  def error(%{error: :list_not_found}), do: %{error: "List not found. Nothing was saved."}

  def error(%{error: :invalid_arguments}),
    do: %{error: "Invalid task arguments. Nothing was saved."}
end
