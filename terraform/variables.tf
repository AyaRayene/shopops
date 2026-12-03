variable "cluster_name" {
  description = "Nom du cluster EKS"
  type        = string
  default     = "eks-shopops"
}

variable "cluster_version" {
  description = "Version de Kubernetes"
  type        = string
  default     = "1.35"
}

variable "vpc_cidr" {
  description = "Plage d'adresses du VPC"
  type        = string
  default     = "10.0.0.0/16"
}
