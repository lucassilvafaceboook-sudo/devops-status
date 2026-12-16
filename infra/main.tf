terraform {
  required_version = ">= 1.4"
}

resource "terraform_data" "painel_simulado" {
  input = {
    environment  = var.environment
    service_name = var.service_name
  }
}