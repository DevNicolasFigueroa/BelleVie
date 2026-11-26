// Add conversation record. user_id siempre sale del token, nunca del body.
query conversation verb=POST {
  api_group = "content"
  auth = "user"

  input {
    enum bot_role? {
      values = ["client", "admin"]
    }

    json messages?
  }

  stack {
    db.get user {
      field_name = "id"
      field_value = $auth.id
    } as $me

    // Solo un admin puede abrir una conversación con el bot de admin.
    precondition ($input.bot_role != "admin" || ($me != null && $me.role == "admin")) {
      error_type = "accessdenied"
      error = "forbidden"
    }

    db.add conversation {
      data = {
        created_at: "now"
        user_id   : $auth.id
        bot_role  : $input.bot_role
        messages  : $input.messages
      }
    } as $conversation
  }

  response = $conversation
  guid = "KeKLijdm72wHxDKGKnIbNnbKKWY"
}
