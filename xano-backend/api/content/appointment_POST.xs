// Create a new appointment with price validation and deposit calculation
// Return the created appointment
query appointment verb=POST {
  api_group = "content"
  auth = "user"

  input {
    // Required treatment ID
    int treatment_id
  
    // Optional treatment option ID
    int option_id?
  
    // Appointment date
    date date
  
    // Appointment time
    text time
  }

  stack {
    // 1. Fetch the treatment record
    db.get treatment {
      field_name = "id"
      field_value = $input.treatment_id
    } as $treatment
  
    // 2. Validate treatment exists
    precondition ($treatment != null) {
      error_type = "notfound"
      error = "treatment not found"
    }
  
    // 3. Set the base price
    var $price {
      value = $treatment.base_price
    }
  
    // 4. Handle optional treatment option
    conditional {
      if ($input.option_id != null) {
        // Fetch the option record
        db.get treatment_option {
          field_name = "id"
          field_value = $input.option_id
        } as $option
      
        // Validate option exists
        precondition ($option != null) {
          error_type = "notfound"
          error = "treatment option not found"
        }
      
        // Update price with option price
        var.update $price {
          value = $option.price
        }
      }
    }
  
    // 5. Calculate deposit (50% of price)
    var $deposit {
      value = $price / 2
    }

    // 6. Validate the slot server-side. The frontend hides weekends, past days
    // and taken hours, but none of that stops a direct API call.
    // Clinic hours: Monday to Friday (ISO day 1-5).
    precondition (($input.date|format_timestamp:"N":"UTC"|to_int) <= 5) {
      error_type = "inputerror"
      error = "La clínica atiende de lunes a viernes"
    }

    // Not in the past (Santiago local date)
    var $today_cl {
      value = now|format_timestamp:"Y-m-d":"America/Santiago"
    }

    precondition (($input.date|to_text) >= $today_cl) {
      error_type = "inputerror"
      error = "No se puede agendar en una fecha pasada"
    }

    // Start of the 30-minute window during which a pending appointment holds its slot
    var $hold_cutoff {
      value = now|transform_timestamp:"-30 minutes":"UTC"
    }

    // A slot is taken when a confirmed appointment holds it, or a pending one
    // was created in the last 30 minutes (a cart hold; older pending
    // appointments from abandoned carts expire and free the slot).
    // Keep this rule in sync with api/content/availability_GET.xs.
    db.query appointment {
      where = $db.appointment.date == $input.date && $db.appointment.time == $input.time && ($db.appointment.status == "confirmed" || ($db.appointment.status == "pending" && $db.appointment.created_at >= $hold_cutoff))
      return = {type: "exists"}
    } as $slot_taken

    precondition ($slot_taken == false) {
      error_type = "inputerror"
      error = "Ese horario ya no está disponible"
    }

    // 7. Create the appointment record
    db.add appointment {
      data = {
        client_id     : $auth.id
        treatment_id  : $input.treatment_id
        option_id     : $input.option_id
        date          : $input.date
        time          : $input.time
        status        : "pending"
        total_price   : $price
        deposit_amount: $deposit
        deposit_status: "pending"
        created_at    : now
      }
    } as $appointment

    // 8. Close the race window: two requests can both pass the check above
    // before either inserts. The earliest record (lowest id) keeps the slot;
    // any later one removes itself and fails.
    db.query appointment {
      where = $db.appointment.date == $input.date && $db.appointment.time == $input.time && $db.appointment.id < $appointment.id && ($db.appointment.status == "confirmed" || ($db.appointment.status == "pending" && $db.appointment.created_at >= $hold_cutoff))
      return = {type: "exists"}
    } as $lost_race

    conditional {
      if ($lost_race) {
        db.del appointment {
          field_name = "id"
          field_value = $appointment.id
        }

        precondition (false) {
          error_type = "inputerror"
          error = "Ese horario ya no está disponible"
        }
      }
    }
  }

  response = $appointment
  guid = "ssUKy8CxVT_uQ129Nwkv-YYvq4I"
}