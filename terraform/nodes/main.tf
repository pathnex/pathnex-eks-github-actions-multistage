resource "aws_eks_node_group" "pathnex-NG" {
  cluster_name    = var.cluster_name
  node_group_name = "pathnex-stages-ng"

  node_role_arn = data.aws_iam_role.lab.arn

  subnet_ids = local.subnet_ids

  version        = "1.35"
  ami_type       = "AL2023_x86_64_STANDARD"
  capacity_type  = "SPOT"
  instance_types = ["c7i-flex.large"]
  disk_size      = 20

  scaling_config {
    desired_size = 1
    min_size     = 1
    max_size     = 2
  }

  update_config {
    max_unavailable = 1
    update_strategy = "DEFAULT"
  }

}

data "aws_iam_role" "lab" {
  name = "${var.cluster_name}-node-role"
}
