// Delete conversation record. Dueño o admin.
query "conversation/{conversation_id}" verb=DELETE {
  api_group = "content"
  auth = "user"

  input {
    int conversation_id? filters=min:1
  }

  stack {
    db.get conversation {
      field_name = "id"
      field_value = $input.conversation_id
    } as $conversation

    precondition ($conversation != null) {
      error_type = "notfound"
      error = "Not Found."
    }

    db.get user {
      field_name = "id"
      field_value = $auth.id
    } as $me

    precondition ($conversation.user_id == $auth.id || ($me != null && $me.role == "admin")) {
      error_type = "accessdenied"
      error = "forbidden"
    }

    db.del conversation {
      field_name = "id"
      field_value = $input.conversation_id
    }
  }

  response = null
  guid = "UnYpGhfEcbkdqqP96mCTku8A1ik"
}
