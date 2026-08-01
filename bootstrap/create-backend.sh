#!/usr/bin/env bash
# Одноразовий bootstrap: створює S3-бакет для зберігання Terraform state.
# Бакет має існувати ДО першого `terraform init`, бо backend не може
# створити сам себе.
#
# Запуск:  ./bootstrap/create-backend.sh
set -euo pipefail

BUCKET="${TF_STATE_BUCKET:-mlops-tfstate-goit-db51e21e}"
REGION="${AWS_REGION:-us-east-1}"
PROFILE="${AWS_PROFILE:-goit-terraform}"

echo "Бакет:   $BUCKET"
echo "Регіон:  $REGION"
echo "Профіль: $PROFILE"
echo

if aws s3api head-bucket --bucket "$BUCKET" --profile "$PROFILE" 2>/dev/null; then
  echo "Бакет $BUCKET вже існує — пропускаю створення."
else
  echo "Створюю бакет $BUCKET ..."
  if [ "$REGION" = "us-east-1" ]; then
    aws s3api create-bucket \
      --bucket "$BUCKET" \
      --region "$REGION" \
      --profile "$PROFILE"
  else
    aws s3api create-bucket \
      --bucket "$BUCKET" \
      --region "$REGION" \
      --create-bucket-configuration "LocationConstraint=$REGION" \
      --profile "$PROFILE"
  fi
fi

echo "Вмикаю версіонування (щоб можна було відкотити зіпсований state) ..."
aws s3api put-bucket-versioning \
  --bucket "$BUCKET" \
  --versioning-configuration Status=Enabled \
  --profile "$PROFILE"

echo "Вмикаю шифрування на боці сервера (AES256) ..."
aws s3api put-bucket-encryption \
  --bucket "$BUCKET" \
  --server-side-encryption-configuration \
  '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}' \
  --profile "$PROFILE"

echo "Закриваю публічний доступ ..."
aws s3api put-public-access-block \
  --bucket "$BUCKET" \
  --public-access-block-configuration \
  "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true" \
  --profile "$PROFILE"

echo
echo "Готово. Backend-бакет $BUCKET налаштований."
