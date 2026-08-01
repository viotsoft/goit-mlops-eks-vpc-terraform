module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.24"

  name               = var.cluster_name
  kubernetes_version = var.kubernetes_version

  # Публічний endpoint потрібен, щоб підключитися kubectl-ом з локальної машини.
  endpoint_public_access = var.endpoint_public_access

  # Той, хто виконує terraform apply, автоматично отримує права
  # cluster-admin у EKS Access Entries — без цього kubectl поверне "Unauthorized".
  enable_cluster_creator_admin_permissions = true

  # ── Дані про мережу приходять з VPC-конфігурації через terraform_remote_state ──
  vpc_id     = local.vpc_id
  subnet_ids = local.node_subnets

  # Базові аддони кластера. vpc-cni / kube-proxy ставляться ДО створення
  # node group-ів (before_compute), інакше ноди не перейдуть у стан Ready.
  addons = {
    vpc-cni = {
      before_compute = true
    }
    kube-proxy = {
      before_compute = true
    }
    eks-pod-identity-agent = {
      before_compute = true
    }
    coredns = {}
  }

  eks_managed_node_groups = {
    # ── Node group №1: звичайні CPU-навантаження ────────────────────────────
    cpu-nodes = {
      name = "cpu-nodes"

      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = var.cpu_node_group.instance_types
      capacity_type  = var.cpu_node_group.capacity_type

      min_size     = var.cpu_node_group.min_size
      max_size     = var.cpu_node_group.max_size
      desired_size = var.cpu_node_group.desired_size

      disk_size = var.cpu_node_group.disk_size

      labels = {
        workload = "cpu"
      }

      tags = {
        NodeGroup = "cpu-nodes"
      }
    }

    # ── Node group №2: ізольований пул під GPU/ML-навантаження ──────────────
    # Taint не дає звичайним подам потрапити сюди: щоб запуститися на цих
    # нодах, под має явно оголосити toleration nvidia.com/gpu.
    gpu-nodes = {
      name = "gpu-nodes"

      ami_type       = var.gpu_node_group.ami_type
      instance_types = var.gpu_node_group.instance_types
      capacity_type  = var.gpu_node_group.capacity_type

      min_size     = var.gpu_node_group.min_size
      max_size     = var.gpu_node_group.max_size
      desired_size = var.gpu_node_group.desired_size

      disk_size = var.gpu_node_group.disk_size

      labels = {
        workload = "gpu"
      }

      taints = {
        gpu = {
          key    = "nvidia.com/gpu"
          value  = "true"
          effect = "NO_SCHEDULE"
        }
      }

      tags = {
        NodeGroup = "gpu-nodes"
      }
    }
  }

  tags = var.tags
}
