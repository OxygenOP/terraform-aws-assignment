terraform {
  required_version = ">= 1.11"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "ap-southeast-2"
  default_tags {
    tags = { Project = "TerraformAssignment" }
  }
}

variable "db_password" {
  type      = string
  sensitive = true
  ephemeral = true
}

data "aws_vpc" "default" {
  default = true
}

data "aws_ssm_parameter" "linux" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "compute" {
  name_prefix = "assignment-compute-"
  vpc_id      = data.aws_vpc.default.id
}

resource "aws_security_group" "database" {
  name_prefix = "assignment-mysql-"
  vpc_id      = data.aws_vpc.default.id
  ingress {
    protocol        = "tcp"
    from_port       = 3306
    to_port         = 3306
    security_groups = [aws_security_group.compute.id]
  }
}

resource "aws_vpc_security_group_egress_rule" "mysql" {
  security_group_id            = aws_security_group.compute.id
  referenced_security_group_id = aws_security_group.database.id
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
}

resource "aws_instance" "server" {
  ami                         = data.aws_ssm_parameter.linux.value
  instance_type               = "t3.micro"
  associate_public_ip_address = false
  vpc_security_group_ids      = [aws_security_group.compute.id]
  metadata_options {
    http_tokens = "required"
  }
  root_block_device {
    encrypted = true
  }
  tags = { Name = "assignment-server" }
}

resource "aws_db_instance" "mysql" {
  identifier             = "assignment-mysql-hs"
  engine                 = "mysql"
  engine_version         = "8.4"
  instance_class         = "db.t4g.micro"
  allocated_storage      = 20
  storage_type           = "gp3"
  storage_encrypted      = true
  db_name                = "assignment"
  username               = "dbadmin"
  password_wo            = var.db_password
  password_wo_version    = 1
  publicly_accessible    = false
  vpc_security_group_ids = [aws_security_group.database.id]
  # Disposable lab database with no user data.
  backup_retention_period = 0
  skip_final_snapshot     = true
}

resource "aws_s3_bucket" "files" {
  bucket_prefix = "hs-assignment-files-"
}

resource "aws_s3_bucket_public_access_block" "files" {
  bucket                  = aws_s3_bucket.files.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

output "ec2_instance_id" {
  value = aws_instance.server.id
}
output "mysql_identifier" {
  value = aws_db_instance.mysql.identifier
}
output "s3_bucket" {
  value = aws_s3_bucket.files.id
}
