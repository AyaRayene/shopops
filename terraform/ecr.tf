locals {
  services = ["ui", "catalog", "cart", "orders", "checkout"]
}

resource "aws_ecr_repository" "services" {
  for_each     = toset(local.services)
  name         = "retail-${each.key}"
  force_delete = true
}
