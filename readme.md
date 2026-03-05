# EKS with Karpenter, Bottlerocket, and Spot Instances

Terraform module that provisions an EKS cluster with:

- **Karpenter** – Node autoscaling based on pod demand
- **Bottlerocket** – Amazon Linux–based OS for nodes (controller group and Karpenter-provisioned nodes)
- **Spot instances** – Karpenter NodePool uses Spot for workload nodes to reduce cost

## Architecture

- **EKS control plane** in intra (private) subnets with public API endpoint
- **VPC** with public subnets (NAT), private subnets (nodes), and intra subnets (control plane)
- **Managed node group** – Small Bottlerocket group that runs the Karpenter controller (not managed by Karpenter)
- **Karpenter** – Installed via Helm with Pod Identity; provisions **Bottlerocket Spot** nodes via NodePool + EC2NodeClass

## Prerequisites

- [Terraform](https://www.terraform.io/downloads) >= 1.5
- [AWS CLI](https://aws.amazon.com/cli/) configured with credentials
- [kubectl](https://kubernetes.io/docs/tasks/tools/)

### Spot instances

Ensure the Spot service-linked role exists (once per account):

```bash
aws iam create-service-linked-role --aws-service-name spot.amazonaws.com
```

If it already exists, you’ll get an error; that’s fine.

## Usage

1. **Initialize and apply**

   ```bash
   terraform init
   terraform plan
   terraform apply
   ```

2. **Configure kubectl**

   ```bash
   aws eks update-kubeconfig --region <your-region> --name eks-karpenter-bottlerocket
   ```

3. **Verify Karpenter and nodes**

   ```bash
   kubectl get nodes
   kubectl get nodepools,ec2nodeclasses -A
   kubectl -n kube-system get pods -l app.kubernetes.io/name=karpenter
   ```

## Optional variables

| Variable | Description | Default |
|----------|-------------|---------|
| `aws_region` | AWS region | `us-east-1` |
| `cluster_name` | EKS cluster name | `eks-karpenter-bottlerocket` |
| `kubernetes_version` | EKS version | `1.31` |
| `vpc_cidr` | VPC CIDR | `10.0.0.0/16` |
| `karpenter_controller_node_instance_types` | Instance types for Karpenter controller node group | `["m5.large"]` |
| `tags` | Resource tags | `{}` |

## NodePool behavior

- **Capacity type:** Spot only (`karpenter.sh/capacity-type: spot`)
- **Instance families:** c, m, r (small, medium, large)
- **Architecture:** amd64
- **Limits:** 1000 CPU total for the pool
- **Disruption:** Consolidation when empty or underutilized; nodes expire after 720h

To run workloads that get nodes from Karpenter, use a pod that doesn’t fit on the controller node group, or add a node selector/affinity for the Karpenter NodePool (e.g. `karpenter.sh/nodepool: bottlerocket-spot`).

## Cleanup

```bash
terraform destroy
```

Remove any remaining EC2 instances or node groups created by Karpenter before destroying if needed.
