variable "environment" {
  description = "Ambiente lógico simulado para o painel"
  type        = string
  default     = "lab-local"
}

variable "service_name" {
  description = "Nome do serviço simulado no recurso terraform_data"
  type        = string
  default     = "painel-status"
}