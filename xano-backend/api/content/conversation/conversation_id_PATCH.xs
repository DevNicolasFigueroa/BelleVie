// Edit conversation record. Dueño o admin. Solo se puede editar messages:
// user_id y bot_role no se pueden reasignar.
query "conversation/{conversation_id}" verb=PATCH {
  api_group = "content"
  auth = "user"

  input {
    int conversation_id? filters=min:1
    json messages
  }

  stack {
    db.get conversation {
      field_name = "id"
      field_value = $input.conversation_id
    } as $existing

    precondition ($existing != null) {
      error_type = "notfound"
      error = "Not Found."
    }

    db.get user {
      field_name = "id"
      field_value = $auth.id
    } as $me

    precondition ($existing.user_id == $auth.id || ($me != null && $me.role == "admin")) {
      error_type = "accessdenied"
      error = "forbidden"
    }

    db.edit conversation {
      field_name = "id"
      field_value = $input.conversation_id
      data = {messages: $input.messages}
    } as $conversation
  }

  response = $conversation
  guid = "tNM8RUMG2ikk5IGKBYJyifaXZqs"
}
