// Horarios ocupados de un día. Cualquier usuario autenticado puede consultarlo:
// devuelve solo las horas (sin datos de otros clientes), a diferencia de
// GET /appointment, que para un cliente devuelve únicamente sus propias citas.
// Keep the "taken" rule in sync with appointment_POST.xs.
query availability verb=GET {
  api_group = "content"
  auth = "user"

  input {
    date date
  }

  stack {
    var $hold_cutoff {
      value = now|transform_timestamp:"-30 minutes":"UTC"
    }

    db.query appointment {
      where = $db.appointment.date == $input.date && ($db.appointment.status == "confirmed" || ($db.appointment.status == "pending" && $db.appointment.created_at >= $hold_cutoff))
      return = {type: "list"}
    } as $slots

    var $taken {
      value = $slots|map:$$.time
    }
  }

  response = $taken
  guid = "oZwCnftj8c3M91iEdDaSVFR6xdY"
}
