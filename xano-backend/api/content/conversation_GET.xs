// Query conversation records. Admin: todas. Cliente: solo las suyas.
query conversation verb=GET {
  api_group = "content"
  auth = "user"

  input {
  }

  stack {
    db.get user {
      field_name = "id"
      field_value = $auth.id
    } as $me

    var $scope {
      value = $auth.id
    }

    conditional {
      if ($me != null && $me.role == "admin") {
        var.update $scope {
          value = null
        }
      }
    }

    db.query conversation {
      where = $db.conversation.user_id ==? $scope
      return = {type: "list"}
    } as $conversation
  }

  response = $conversation
  guid = "3S0Js4HmzFjOVyFwhcKDQfN7kts"
}
