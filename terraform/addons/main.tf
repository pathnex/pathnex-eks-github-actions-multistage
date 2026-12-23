resource "aws_eks_addon" "coredns" {
  cluster_name                = var.cluster_name
  addon_name                  = "coredns"
  addon_version               = local.addon_versions.coredns
  resolve_conflicts_on_create = "OVERWRITE"
}

resource "aws_eks_addon" "node_monitoring" {
  cluster_name                = var.cluster_name
  addon_name                  = "eks-node-monitoring-agent"
  addon_version               = local.addon_versions.node_monitoring
  resolve_conflicts_on_create = "OVERWRITE"
}

resource "aws_eks_addon" "pod_identity" {
  cluster_name                = var.cluster_name
  addon_name                  = "eks-pod-identity-agent"
  addon_version               = local.addon_versions.pod_identity
  resolve_conflicts_on_create = "OVERWRITE"
}

resource "aws_eks_addon" "external_dns" {
  cluster_name                = var.cluster_name
  addon_name                  = "external-dns"
  addon_version               = local.addon_versions.external_dns
  resolve_conflicts_on_create = "OVERWRITE"
}

resource "aws_eks_addon" "kube_proxy" {
  cluster_name                = var.cluster_name
  addon_name                  = "kube-proxy"
  addon_version               = local.addon_versions.kube_proxy
  resolve_conflicts_on_create = "OVERWRITE"
}

resource "aws_eks_addon" "metrics_server" {
  cluster_name                = var.cluster_name
  addon_name                  = "metrics-server"
  addon_version               = local.addon_versions.metrics_server
  resolve_conflicts_on_create = "OVERWRITE"
}

resource "aws_eks_addon" "vpc_cni" {
  cluster_name                = var.cluster_name
  addon_name                  = "vpc-cni"
  addon_version               = local.addon_versions.vpc_cni
  resolve_conflicts_on_create = "OVERWRITE"
}

data "aws_iam_role" "csi" {
  name = "${var.cluster_name}-ebs-csi-role"
}
resource "aws_eks_pod_identity_association" "ebs_csi" {
  cluster_name    = var.cluster_name
  namespace       = "kube-system"
  service_account = "ebs-csi-controller-sa"
  role_arn        = data.aws_iam_role.csi.arn

  depends_on = [aws_eks_addon.pod_identity]
}

locals {
  addon_versions = {
    coredns         = "v1.14.3-eksbuild.3"
    node_monitoring = "v1.7.0-eksbuild.1"
    pod_identity    = "v1.3.10-eksbuild.3"
    external_dns    = "v0.21.0-eksbuild.6"
    kube_proxy      = "v1.35.3-eksbuild.13"
    metrics_server  = "v0.9.0-eksbuild.5"
    vpc_cni         = "v1.22.4-eksbuild.3"
  }
}
