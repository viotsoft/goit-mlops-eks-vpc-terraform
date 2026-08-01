# Створення VPC та EKS-кластера через Terraform

Terraform-проєкт, який автоматизує створення базової AWS-інфраструктури для
майбутніх ML-сервісів: **VPC** (публічні + приватні підмережі, NAT gateway) та
**EKS-кластер** з двома окремими managed node group-ами — для CPU- та
GPU/ML-навантажень.

Дві конфігурації повністю незалежні й запускаються окремо. Звʼязок між ними —
**лише через `terraform_remote_state`**: `eks/` читає output-и зі state-файлу,
який створює `vpc/`. Кореневого `main.tf`, який викликав би `./vpc` і `./eks`
одночасно, у проєкті свідомо немає.

---

## Структура проєкту

```
eks-vpc-cluster/
├── bootstrap/
│   └── create-backend.sh     # одноразове створення S3-бакета під state
├── vpc/
│   ├── main.tf               # модуль terraform-aws-modules/vpc/aws
│   ├── variables.tf
│   ├── outputs.tf            # vpc_id, public_subnets, private_subnets
│   ├── terraform.tf          # required_version, required_providers, provider
│   └── backend.tf            # S3 backend, key = vpc/terraform.tfstate
├── eks/
│   ├── main.tf               # модуль terraform-aws-modules/eks/aws + node groups
│   ├── variables.tf
│   ├── outputs.tf
│   ├── terraform.tf
│   ├── backend.tf            # S3 backend, key = eks/terraform.tfstate
│   └── data.tf               # terraform_remote_state → output-и з vpc/
└── README.md
```

## Що саме створюється

**`vpc/`** — модуль [`terraform-aws-modules/vpc/aws`](https://registry.terraform.io/modules/terraform-aws-modules/vpc/aws) `~> 6.6`:

| Ресурс | Значення |
|---|---|
| CIDR VPC | `10.0.0.0/16` |
| Availability zones | `us-east-1a`, `us-east-1b`, `us-east-1c` |
| Public subnets | `10.0.101.0/24`, `10.0.102.0/24`, `10.0.103.0/24` |
| Private subnets | `10.0.1.0/24`, `10.0.2.0/24`, `10.0.3.0/24` |
| NAT gateway | увімкнений, один на всю VPC (`single_nat_gateway = true`) |
| DNS | `enable_dns_hostnames`, `enable_dns_support` |
| Теги підмереж | `kubernetes.io/role/elb`, `kubernetes.io/role/internal-elb` |

Output-и: `vpc_id`, `public_subnets`, `private_subnets` (+ `vpc_cidr_block`, `azs`, `nat_public_ips`).

**`eks/`** — модуль [`terraform-aws-modules/eks/aws`](https://registry.terraform.io/modules/terraform-aws-modules/eks/aws) `~> 21.24`:

| Параметр | Значення |
|---|---|
| Імʼя кластера | `mlops-goit-eks` |
| Версія Kubernetes | `1.36` |
| VPC / підмережі | з `terraform_remote_state` (worker nodes у **private subnets**) |
| Public API endpoint | увімкнений (щоб працював `kubectl` з локальної машини) |
| Аддони | `vpc-cni`, `kube-proxy`, `eks-pod-identity-agent`, `coredns` |
| Node group `cpu-nodes` | `c7i-flex.large` (2 vCPU / 4 GiB), desired 1 / max 2, label `workload=cpu` |
| Node group `gpu-nodes` | `t3.small` (2 vCPU / 2 GiB), desired 1 / max 2, label `workload=gpu`, taint `nvidia.com/gpu=true:NoSchedule` |

### Чому саме такі типи інстансів

На AWS-акаунтах з тарифним планом **Free** (за замовчуванням для всіх нових
акаунтів) можна запускати лише free-tier-eligible типи інстансів. Спроба підняти
node group на `t3.medium` завершується помилкою:

```
AsgInstanceLaunchFailures: Could not launch On-Demand Instances.
InvalidParameterCombination - The specified instance type is not eligible for Free Tier.
```

Актуальний список дозволених типів:

```bash
aws ec2 describe-instance-types --filters "Name=free-tier-eligible,Values=true" \
  --profile goit-terraform --region us-east-1 \
  --query 'InstanceTypes[].[InstanceType,VCpuInfo.DefaultVCpus,MemoryInfo.SizeInMiB]' \
  --output table
```

Обидві node group-и використовують типи з цього списку. Різні типи для різних
груп обрані свідомо — це показує, що node group-и можуть мати різні
характеристики під різні класи навантажень.

Щоб зняти обмеження, тарифний план акаунта треба перемкнути на **Paid** у
консолі AWS Billing → *Free Tier* → *Upgrade plan*.

### Чому `gpu-nodes` на CPU-інстансах

Друга node group **імітує** GPU-пул і демонструє принцип workload-ізоляції, а не
реальні GPU-інстанси. Причини:

1. На новому AWS-акаунті квота на `G`/`P`-інстанси за замовчуванням **нульова** —
   потрібен окремий запит на збільшення ліміту (розглядається кілька днів).
2. GPU-інстанси не є free-tier-eligible, тому на плані Free не запускаються взагалі.
3. `g4dn.xlarge` коштує ≈ **$0.526/год** проти ≈ **$0.02/год** у `t3.small`.

Ізоляція навантажень реалізована повноцінно й працює точно так само, як з
реальними GPU: під потрапить на `gpu-nodes` лише якщо явно оголосить toleration.

```yaml
nodeSelector:
  workload: gpu
tolerations:
  - key: nvidia.com/gpu
    operator: Equal
    value: "true"
    effect: NoSchedule
```

Щоб перевести пул на реальні GPU — достатньо змінити змінну `gpu_node_group`
(без правок коду):

```bash
terraform apply \
  -var='gpu_node_group={instance_types=["g4dn.xlarge"],capacity_type="ON_DEMAND",min_size=1,max_size=1,desired_size=1,disk_size=50,ami_type="AL2023_x86_64_NVIDIA"}'
```

---

## Передумови

| Інструмент | Мінімальна версія | Перевірка |
|---|---|---|
| Terraform | 1.5.7+ (S3-локи потребують 1.10+) | `terraform version` |
| AWS CLI | v2 | `aws --version` |
| kubectl | 1.31+ | `kubectl version --client` |

### 1. Налаштування доступу до AWS

У консолі AWS створіть IAM-користувача з політикою `AdministratorAccess`
(для навчального завдання) і згенеруйте йому access key типу
*Command Line Interface (CLI)*. Далі:

```bash
aws configure --profile goit-terraform
```

Значення, які потрібно ввести:

```
AWS Access Key ID     : <ваш ключ>
AWS Secret Access Key : <ваш секрет>
Default region name   : us-east-1
Default output format : json
```

Перевірка:

```bash
aws sts get-caller-identity --profile goit-terraform
```

### 2. Створення S3-бакета під Terraform state

Backend не може створити сам себе, тому бакет створюється один раз окремо:

```bash
./bootstrap/create-backend.sh
```

Скрипт створює бакет `mlops-tfstate-goit-db51e21e`, вмикає версіонування,
шифрування AES256 і блокує публічний доступ.

> Імʼя S3-бакета унікальне на весь AWS. Якщо воно вже зайняте — задайте своє:
> `TF_STATE_BUCKET=my-unique-bucket ./bootstrap/create-backend.sh` і замініть
> значення у `vpc/backend.tf`, `eks/backend.tf` та у змінній `tf_state_bucket`
> у `eks/variables.tf`.

Блокування state реалізоване через `use_lockfile = true` (lock-файл у самому
S3), тому окрема DynamoDB-таблиця не потрібна.

---

## Запуск

Порядок обовʼязковий: спочатку `vpc/`, потім `eks/` — EKS читає output-и з
VPC state.

### Крок 1 — VPC

```bash
cd vpc
terraform init
terraform apply
```

Триває ≈ 2–3 хвилини. Після завершення:

```bash
terraform output
```

### Крок 2 — EKS

```bash
cd ../eks
terraform init
terraform apply
```

Триває ≈ 12–18 хвилин (control plane ≈ 9 хв, node group-и ≈ 3–5 хв).

---

## Перевірка

```bash
aws eks --region us-east-1 update-kubeconfig \
  --name mlops-goit-eks --profile goit-terraform

kubectl get nodes
```

Очікуваний результат — worker nodes у статусі `Ready`:

```
NAME                         STATUS   ROLES    AGE   VERSION
ip-10-0-1-42.ec2.internal    Ready    <none>   3m    v1.36.x
ip-10-0-2-17.ec2.internal    Ready    <none>   3m    v1.36.x
```

Перевірка розподілу по node group-ах і taint-ів:

```bash
kubectl get nodes -L workload -L eks.amazonaws.com/nodegroup
kubectl describe nodes -l workload=gpu | grep -i taint
```

Скриншоти перевірок — у [`docs/screenshots/`](docs/screenshots/).

![kubectl get nodes](docs/screenshots/01-kubectl-get-nodes.png)

Перевірка, що workload-ізоляція справді працює: под із `nodeSelector:
workload=gpu` **без** toleration лишається `Pending`, а з toleration —
запускається на GPU-ноді.

![workload isolation](docs/screenshots/07-workload-isolation.png)

---

## Видалення ресурсів

Порядок важливий і зворотний до створення: EKS залежить від VPC, тому спершу
видаляється кластер разом з node group-ами, і лише потім мережа. Якщо спробувати
навпаки, `terraform destroy` у `vpc/` зависне на ENI, які тримає кластер.

```bash
cd eks
terraform destroy

cd ../vpc
terraform destroy
```

За бажанням прибрати й backend-бакет:

```bash
aws s3 rm s3://mlops-tfstate-goit-db51e21e --recursive --profile goit-terraform
aws s3api delete-bucket --bucket mlops-tfstate-goit-db51e21e --profile goit-terraform
```

### Орієнтовна вартість

| Ресурс | Ціна |
|---|---|
| EKS control plane | $0.10/год |
| NAT gateway | ≈ $0.045/год + трафік |
| `c7i-flex.large` + `t3.small` | ≈ $0.06/год |
| **Разом** | **≈ $0.21/год** (≈ $5/добу) |

S3 під state — в межах кількох центів. Не забудьте `terraform destroy` після
перевірки.

---

## Можливі проблеми

**`InvalidClientTokenId` / `ExpiredToken`** — access key недійсний. Перегенеруйте
ключ і повторіть `aws configure --profile goit-terraform`.

**`BucketAlreadyExists`** — імʼя бакета зайняте кимось іншим у світі. Див.
примітку в розділі про bootstrap.

**`VcpuLimitExceeded`** — на новому AWS-акаунті ліміт On-Demand Standard
інстансів становить 5 vCPU. Дві ноди по 2 vCPU = 4 vCPU і вміщаються, але якщо
збільшити `desired_size` — потрібен запит на підвищення квоти в Service Quotas.
Перевірити поточний ліміт:

```bash
aws service-quotas get-service-quota --service-code ec2 --quota-code L-1216C47A \
  --profile goit-terraform --region us-east-1 --query 'Quota.Value'
```

**`The specified instance type is not eligible for Free Tier`** — акаунт на
тарифному плані Free. Див. розділ «Чому саме такі типи інстансів».

**`Unsupported Kubernetes version`** — версію `1.36` вже виведено з підтримки.
Дивимо актуальні (і перевіряємо, що версія у `STANDARD_SUPPORT`, бо в
`EXTENDED_SUPPORT` control plane коштує $0.60/год замість $0.10/год):

```bash
aws eks describe-cluster-versions --profile goit-terraform --region us-east-1 \
  --query 'clusterVersions[].[clusterVersion,status]' --output text
```

потім `terraform apply -var 'kubernetes_version=<нова версія>'`.

**`Unauthorized` у `kubectl get nodes`** — kubeconfig згенеровано під інший
профіль. Перевірте, що `update-kubeconfig` виконано з `--profile goit-terraform`.
Права cluster-admin для творця кластера вже видані через
`enable_cluster_creator_admin_permissions = true`.

**Ноди в стані `NotReady`** — аддон `vpc-cni` не встановився. Перевірка:

```bash
kubectl -n kube-system get pods
aws eks describe-addon --cluster-name mlops-goit-eks --addon-name vpc-cni \
  --region us-east-1 --profile goit-terraform
```

**`terraform destroy` у `vpc/` не завершується** — спочатку має бути видалений
EKS. Перевірте, що в `eks/` `terraform destroy` пройшов до кінця.
