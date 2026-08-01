# Скриншоти

## Готові (згенеровані з реального виводу команд)

| Файл | Що показує | Критерій |
|---|---|---|
| `01-kubectl-get-nodes.png` | worker nodes у статусі `Ready` з мітками node group і `workload` | 11 |
| `02-project-structure.png` | структура проєкту: окремі `vpc/` і `eks/`, усі потрібні `.tf`-файли | 3, 4, 5 |
| `03-vpc-outputs.png` | output-и VPC: `vpc_id`, `public_subnets`, `private_subnets` | 6 |
| `04-eks-outputs.png` | output-и EKS + `vpc_id_from_remote_state` — доказ роботи `terraform_remote_state` | 7, 8 |
| `05-eks-cluster-aws.png` | кластер `ACTIVE` і дві node group-и очима AWS CLI | 8 |
| `06-vpc-subnets-state.png` | VPC, 6 підмереж по 3 AZ, обидва state-файли в S3 | 1, 9 |
| `07-workload-isolation.png` | под без toleration лишається `Pending`, з toleration — `Running` на gpu-ноді | 8 |

## Що зняти в консолі AWS

Скриншоти консолі треба зробити вручну (Cmd+Shift+4). Робити їх, **поки
інфраструктура ще не видалена**. Регіон у консолі — **N. Virginia (us-east-1)**.

| # | Сторінка | Посилання | Що має бути у кадрі |
|---|---|---|---|
| 1 | EKS → Clusters | [консоль](https://us-east-1.console.aws.amazon.com/eks/clusters?region=us-east-1) | `mlops-goit-eks`, статус `Active`, версія `1.36` |
| 2 | Кластер → Compute | [консоль](https://us-east-1.console.aws.amazon.com/eks/clusters/mlops-goit-eks?region=us-east-1&selectedTab=cluster-compute-tab) | обидві node group-и `cpu-nodes` / `gpu-nodes` у статусі `Active` |
| 3 | Кластер → Overview → Resources → Nodes | [консоль](https://us-east-1.console.aws.amazon.com/eks/clusters/mlops-goit-eks?region=us-east-1&selectedTab=cluster-resources-tab) | дві ноди у статусі `Ready` |
| 4 | Кластер → Networking | [консоль](https://us-east-1.console.aws.amazon.com/eks/clusters/mlops-goit-eks?region=us-east-1&selectedTab=cluster-networking-tab) | VPC `vpc-0f47b352b61be94f9` і приватні підмережі |
| 5 | VPC → Your VPCs | [консоль](https://us-east-1.console.aws.amazon.com/vpcconsole/home?region=us-east-1#vpcs:) | `mlops-goit-vpc`, CIDR `10.0.0.0/16` |
| 6 | VPC → Subnets | [консоль](https://us-east-1.console.aws.amazon.com/vpcconsole/home?region=us-east-1#subnets:) | 6 підмереж (3 public + 3 private) у трьох AZ |
| 7 | VPC → NAT gateways | [консоль](https://us-east-1.console.aws.amazon.com/vpcconsole/home?region=us-east-1#NatGateways:) | NAT gateway у статусі `Available` |
| 8 | S3 → бакет зі state | [консоль](https://us-east-1.console.aws.amazon.com/s3/buckets/mlops-tfstate-goit-db51e21e?region=us-east-1&tab=objects) | префікси `vpc/` і `eks/` з файлами `terraform.tfstate` |
| 9 | EC2 → Instances | [консоль](https://us-east-1.console.aws.amazon.com/ec2/home?region=us-east-1#Instances:) | два інстанси `c7i-flex.large` і `t3.small` у стані `running` |

Мінімум для здачі — пункти 1, 2, 5, 6. Решта підсилює доказову базу.

Складати сюди ж, з іменами `10-eks-clusters.png`, `11-eks-compute.png` і далі за
списком.
