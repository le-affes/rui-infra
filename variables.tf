variable "aws_region" {
  description = "Região AWS escolhida para as tabelas de teste."
  type        = string
  default     = "us-east-1"
}
variable "aws_account_id" {
  description = "ID da conta autorizada, com 12 dígitos."
  type        = string
  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "Informe um ID de conta AWS com 12 dígitos."
  }
}
variable "name_prefix" {
  description = "Prefixo dos nomes das tabelas."
  type        = string
  default     = "rui"
  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]{3,180}$", var.name_prefix))
    error_message = "Use de 3 a 180 caracteres: letras, números, ponto, hífen ou sublinhado."
  }
}
