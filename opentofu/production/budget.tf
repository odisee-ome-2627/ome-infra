variable "billing_account" {
  description = "ID of the billing account (XXXXXX-XXXXXX-XXXXXX). Not in Git: set TF_VAR_billing_account."
  type        = string
}

# Google stores the budget with the project number, not the ID: using the number avoids a
# change at every plan.
data "google_project" "this" {
  project_id = "ome-production"
}

resource "google_project_service" "billingbudgets" {
  project            = "ome-production"
  service            = "billingbudgets.googleapis.com"
  disable_on_destroy = false
}

# Mails the billing administrators at 50, 90 and 100 % of the credits left. It only warns:
# when the credits run out without a payment method, Google stops the VM.
resource "google_billing_budget" "credits" {
  billing_account = var.billing_account
  display_name    = "ome-production credits"

  budget_filter {
    projects = ["projects/${data.google_project.this.number}"]
    # Count the cost before credits; with credits the spend stays 0 and no alert is sent.
    credit_types_treatment = "EXCLUDE_ALL_CREDITS"

    # The credits left on 4-12-2026, until the end of the project (and a month of margin).
    custom_period {
      start_date {
        year  = 2026
        month = 12
        day   = 4
      }
      end_date {
        year  = 2027
        month = 2
        day   = 28
      }
    }
  }

  amount {
    specified_amount {
      currency_code = "USD"
      units         = "42"
    }
  }

  threshold_rules {
    threshold_percent = 0.5
  }
  threshold_rules {
    threshold_percent = 0.9
  }
  threshold_rules {
    threshold_percent = 1.0
  }

  depends_on = [google_project_service.billingbudgets]
}
