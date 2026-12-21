variable "name" { type = string }
variable "cidr" { type = string }

variable "az_count" {
  type    = number
  default = 2
}

variable "single_nat_gateway" {
  description = "Use one NAT Gateway for all AZs (cheaper, for non-prod)"
  type        = bool
  default     = true
}

variable "peer_vpc_id" {
  type    = string
  default = ""
}

variable "peer_vpc_cidr" {
  type    = string
  default = ""
}

variable "tags" {
  type    = map(string)
  default = {}
}
