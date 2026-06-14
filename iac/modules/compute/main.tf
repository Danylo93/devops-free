data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-kernel-*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

data "aws_caller_identity" "current" {}
data "aws_region" "current" {}

locals {
  ecr_registry = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${data.aws_region.current.name}.amazonaws.com"
}

# IAM role para o EC2 conseguir fazer pull de imagens do ECR
resource "aws_iam_role" "ec2" {
  name = "k3s-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ecr_read" {
  role       = aws_iam_role.ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_instance_profile" "ec2" {
  name = "k3s-ec2-profile"
  role = aws_iam_role.ec2.name
}

# Control plane — t3.micro (Free Tier)
resource "aws_instance" "control_plane" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = "t3.micro"
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [var.sg_ec2_id]
  key_name               = var.key_name
  iam_instance_profile   = aws_iam_instance_profile.ec2.name

  user_data_replace_on_change = true

  user_data = base64encode(<<-USERDATA
    #!/bin/bash
    set -e
    REGION="${data.aws_region.current.name}"
    ECR_REGISTRY="${local.ecr_registry}"

    # --- k3s ---
    curl -sfL https://get.k3s.io | K3S_TOKEN="${var.k3s_token}" INSTALL_K3S_EXEC="server --write-kubeconfig-mode=644" sh -
    systemctl enable k3s
    export KUBECONFIG=/etc/rancher/k3s/k3s.yaml

    until kubectl get nodes 2>/dev/null | grep -q "Ready"; do sleep 5; done

    # --- ECR pull secret ---
    cat > /usr/local/bin/refresh-ecr-secret.sh <<'SCRIPT'
    #!/bin/bash
    export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
    REGION=$(curl -s http://169.254.169.254/latest/meta-data/placement/region)
    TOKEN=$(aws ecr get-login-password --region $REGION)
    REGISTRY=$(aws sts get-caller-identity --query Account --output text).dkr.ecr.$REGION.amazonaws.com
    for NS in default argocd; do
      kubectl create namespace $NS --dry-run=client -o yaml | kubectl apply -f -
      kubectl create secret docker-registry ecr-pull-secret \
        --docker-server=$REGISTRY \
        --docker-username=AWS \
        --docker-password=$TOKEN \
        --namespace=$NS \
        --dry-run=client -o yaml | kubectl apply -f -
    done
    SCRIPT
    chmod +x /usr/local/bin/refresh-ecr-secret.sh
    /usr/local/bin/refresh-ecr-secret.sh
    echo "0 */6 * * * root /usr/local/bin/refresh-ecr-secret.sh" > /etc/cron.d/ecr-refresh

    # --- ArgoCD ---
    kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
    kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

    until kubectl get deploy argocd-server -n argocd 2>/dev/null | grep -q "1/1"; do sleep 10; done

    # Modo inseguro (HTTP) para expor via NodePort sem certificado
    kubectl patch deployment argocd-server -n argocd \
      --type=json \
      -p='[{"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--insecure"}]'

    kubectl patch svc argocd-server -n argocd \
      -p '{"spec":{"type":"NodePort","ports":[{"port":80,"targetPort":8080,"nodePort":30808,"protocol":"TCP"}]}}'
    USERDATA
  )

  tags = { Name = "k3s-control-plane", Role = "control-plane" }
}

resource "aws_instance" "workers" {
  count                  = var.worker_count
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = "t3.micro"
  subnet_id              = var.public_subnet_id
  vpc_security_group_ids = [var.sg_ec2_id]
  key_name               = var.key_name
  iam_instance_profile   = aws_iam_instance_profile.ec2.name

  user_data_replace_on_change = true

  user_data = base64encode(<<-USERDATA
    #!/bin/bash
    sleep 120
    curl -sfL https://get.k3s.io | K3S_URL=https://${aws_instance.control_plane.private_ip}:6443 K3S_TOKEN="${var.k3s_token}" sh -
    systemctl enable k3s-agent
    USERDATA
  )

  depends_on = [aws_instance.control_plane]
  tags = { Name = "k3s-worker-${count.index + 1}", Role = "worker" }
}
