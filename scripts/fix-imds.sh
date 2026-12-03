#!/bin/bash
# Autorise les pods à utiliser les droits du rôle LabRole (hop limit = 2)
for i in $(aws ec2 describe-instances --filters "Name=tag:eks:cluster-name,Values=eks-shopops" "Name=instance-state-name,Values=running" --query 'Reservations[].Instances[].InstanceId' --output text --region us-east-1); do
  aws ec2 modify-instance-metadata-options --instance-id $i --http-put-response-hop-limit 2 --http-tokens required --region us-east-1
done
