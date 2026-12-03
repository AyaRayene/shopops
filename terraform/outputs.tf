output "cluster_name" {
  value = aws_eks_cluster.shopops.name
}

output "ecr_urls" {
  value = { for k, r in aws_ecr_repository.services : k => r.repository_url }
}

output "carts_table" {
  value = aws_dynamodb_table.carts.name
}
