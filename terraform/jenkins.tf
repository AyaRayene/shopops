data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

resource "aws_security_group" "jenkins" {
  name        = "shopops-jenkins-sg"
  description = "Acces SSH et Jenkins"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["18.206.107.24/29"]
  }

  ingress {
    description = "Jenkins UI et webhook GitHub"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "shopops-jenkins-sg" }
}

resource "aws_instance" "jenkins" {
  ami                         = data.aws_ami.al2023.id
  instance_type               = "t3.small"
  subnet_id                   = aws_subnet.public[0].id
  vpc_security_group_ids      = [aws_security_group.jenkins.id]
  iam_instance_profile        = "LabInstanceProfile"
  key_name                    = "vockey"
  associate_public_ip_address = true
  user_data                   = file("${path.module}/jenkins-userdata.sh")

  lifecycle {
    ignore_changes = [ami, user_data]
  }

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
  }

  tags = { Name = "shopops-jenkins" }
}

output "jenkins_url" {
  value = "http://${aws_eip.jenkins.public_ip}:8080"
}

# Adresse IP fixe pour Jenkins : le webhook GitHub ne change plus d'adresse
resource "aws_eip" "jenkins" {
  domain   = "vpc"
  instance = aws_instance.jenkins.id

  tags = { Name = "shopops-jenkins-eip" }
}
