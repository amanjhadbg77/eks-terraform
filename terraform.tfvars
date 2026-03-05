aws_region            = "us-east-1"
cluster_name          = "eks-karpenter-cluster"
kubernetes_version     = "1.31"
vpc_cidr              = "10.0.0.0/16"

karpenter_controller_node_instance_types = ["m5.medium"]

tags = {
  Project = "eks-karpenter"
  ManagedBy = "terraform"
}
