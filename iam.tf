# LocalStack: as roles são criadas aqui. AWS Academy: o Learner Lab não permite criar roles, então o cluster e os
# nodes usam a LabRole já existente na conta.
locals {
  eks_cluster_role_arn = local.is_localstack ? aws_iam_role.eks_cluster[0].arn : data.aws_iam_role.lab[0].arn
  eks_node_role_arn    = local.is_localstack ? aws_iam_role.eks_node[0].arn : data.aws_iam_role.lab[0].arn
}

data "aws_iam_role" "lab" {
  count = local.is_localstack ? 0 : 1

  name = "LabRole"
}

data "aws_iam_policy_document" "eks_cluster_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["eks.amazonaws.com"]
    }
  }
}

data "aws_iam_policy_document" "eks_node_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "eks_cluster" {
  count = local.is_localstack ? 1 : 0

  name               = "${local.cluster_name}-eks-cluster"
  assume_role_policy = data.aws_iam_policy_document.eks_cluster_assume.json
}

resource "aws_iam_role_policy_attachment" "eks_cluster" {
  count = local.is_localstack ? 1 : 0

  role       = aws_iam_role.eks_cluster[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
}

resource "aws_iam_role" "eks_node" {
  count = local.is_localstack ? 1 : 0

  name               = "${local.cluster_name}-eks-node"
  assume_role_policy = data.aws_iam_policy_document.eks_node_assume.json
}

resource "aws_iam_role_policy_attachment" "eks_node" {
  for_each = local.is_localstack ? toset([
    "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
    "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",
    "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly",
  ]) : toset([])

  role       = aws_iam_role.eks_node[0].name
  policy_arn = each.value
}
