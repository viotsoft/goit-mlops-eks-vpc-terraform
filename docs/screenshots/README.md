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

---

## Що зняти в консолі AWS

Знімати **до `terraform destroy`**. Регіон у правому верхньому куті консолі має
бути **N. Virginia (us-east-1)** — інакше сторінки будуть порожні.

Якщо посилання з фільтром відкривається без фільтра — просто вставте ID у поле
пошуку на сторінці.

### Обовʼязкові

**1. EKS → Clusters** — [відкрити](https://us-east-1.console.aws.amazon.com/eks/clusters?region=us-east-1)
Кластер `mlops-goit-eks`, статус `Active`, Kubernetes `1.36`.
→ `10-eks-clusters.png`

**2. Кластер → Compute** — [відкрити](https://us-east-1.console.aws.amazon.com/eks/clusters/mlops-goit-eks?region=us-east-1&selectedTab=cluster-compute-tab)
Блок **Node groups (2)**: `cpu-nodes-…` і `gpu-nodes-…`, обидві `Active`.
Нижче — **Nodes (2)** з типами `c7i-flex.large` і `t3.small`.
→ `11-eks-compute.png`

**3. VPC → Your VPCs** — [відкрити](https://us-east-1.console.aws.amazon.com/vpcconsole/home?region=us-east-1#vpcs:search=vpc-0f47b352b61be94f9)
`mlops-goit-vpc`, CIDR `10.0.0.0/16`, стан `Available`.
→ `12-vpc.png`

**4. VPC → Subnets** — [відкрити](https://us-east-1.console.aws.amazon.com/vpcconsole/home?region=us-east-1#subnets:search=vpc-0f47b352b61be94f9)
6 підмереж: 3 public (`10.0.101–103.0/24`) і 3 private (`10.0.1–3.0/24`)
у зонах `us-east-1a/b/c`.
→ `13-subnets.png`

### Бажані — підсилюють доказову базу

**5. Кластер → Resources → Nodes** — [відкрити](https://us-east-1.console.aws.amazon.com/eks/clusters/mlops-goit-eks?region=us-east-1&selectedTab=cluster-resources-tab)
Дві ноди у статусі `Ready` — те саме, що показує `kubectl get nodes`, але з боку AWS.
→ `14-eks-nodes.png`

**6. Кластер → Networking** — [відкрити](https://us-east-1.console.aws.amazon.com/eks/clusters/mlops-goit-eks?region=us-east-1&selectedTab=cluster-networking-tab)
VPC `vpc-0f47b352b61be94f9` і приватні підмережі, які кластер отримав через
`terraform_remote_state`. Найкращий візуальний доказ критерію 7.
→ `15-eks-networking.png`

**7. VPC → NAT gateways** — [відкрити](https://us-east-1.console.aws.amazon.com/vpcconsole/home?region=us-east-1#NatGateways:)
`nat-08f14704a1f5c984a`, стан `Available`, Elastic IP `3.224.224.179`.
→ `16-nat-gateway.png`

**8. S3 → бакет зі state** — [відкрити](https://us-east-1.console.aws.amazon.com/s3/buckets/mlops-tfstate-goit-db51e21e?region=us-east-1&tab=objects)
Два префікси — `vpc/` і `eks/`, у кожному `terraform.tfstate`.
Доказ, що backend працює і конфігурації мають окремі state.
→ `17-s3-state.png`

**9. EC2 → Instances** — [відкрити](https://us-east-1.console.aws.amazon.com/ec2/v2/home?region=us-east-1#Instances:instanceState=running)
`i-0450b30ca64bedc9f` (`c7i-flex.large`) і `i-0b032f46d4d26443f` (`t3.small`),
стан `Running`.
→ `18-ec2-instances.png`

**10. Кластер → Add-ons** — [відкрити](https://us-east-1.console.aws.amazon.com/eks/clusters/mlops-goit-eks?region=us-east-1&selectedTab=cluster-add-ons-tab)
`vpc-cni`, `kube-proxy`, `coredns`, `eks-pod-identity-agent` — усі `Active`.
→ `19-eks-addons.png`

---

## Довідка: ID ресурсів

| Ресурс | Значення |
|---|---|
| Кластер | `mlops-goit-eks` |
| VPC | `vpc-0f47b352b61be94f9` (`10.0.0.0/16`) |
| Private subnets | `subnet-038178d32d1cd1711`, `subnet-022cef0baf95c8ff6`, `subnet-036d5252e70449333` |
| Public subnets | `subnet-01913cf8bf4db81c3`, `subnet-0b727342c307a8aac`, `subnet-0d340ac1835e520b5` |
| NAT gateway | `nat-08f14704a1f5c984a` / EIP `3.224.224.179` |
| Node group CPU | `cpu-nodes-c6d087dc47536f91a0852ffa8b` |
| Node group GPU | `gpu-nodes-d2a39859171c4517f57c2a9c2c` |
| S3-бакет зі state | `mlops-tfstate-goit-db51e21e` |

## Після зйомки

```bash
git add -A
git commit -m "docs: скриншоти консолі AWS"
git push
```
