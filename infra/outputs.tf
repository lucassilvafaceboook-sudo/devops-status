output "simulador_alvo" {
  description = "Identificador e ambiente configurados no recurso local"
  value       = "${terraform_data.painel_simulado.output.service_name} (${terraform_data.painel_simulado.output.environment})"
}