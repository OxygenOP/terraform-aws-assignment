# Provisioning EC2, MySQL RDS and S3 with Terraform

**Hassam Sohail** · AWS Sydney (`ap-southeast-2`)

Repository for verification: https://github.com/OxygenOP/terraform-aws-assignment

I used [main.tf](main.tf) to provision three AWS services in one Terraform deployment. The plan included seven resources because the configuration also created two security groups, one outbound rule and one S3 public access block.

| Service | Configuration |
| --- | --- |
| EC2 | Amazon Linux 2023 on a `t3.micro`, encrypted root volume, no public IP or inbound rules |
| Amazon RDS | MySQL 8.4 on a `db.t4g.micro`, 20 GiB encrypted gp3 storage, private access |
| Amazon S3 | A uniquely named bucket with all four public access restrictions enabled |

The EC2 security group allows outbound MySQL traffic to the database security group on TCP port 3306. The database accepts connections on that port only from the EC2 security group.

## Deployment evidence

The screenshots show command output from my deployment. I omitted repeated progress messages and condensed the plan to the resource list and totals.

### 1. Terraform plan

![Terraform plan showing seven resources](evidence/plan.png)

### 2. Terraform apply

![Terraform apply and resource identifiers](evidence/apply.png)

### 3. AWS verification

I checked the EC2 and RDS states and the S3 bucket location and public access settings using the AWS CLI.

![AWS CLI results](evidence/results.png)

### 4. Cleanup

I destroyed the lab resources after verification to conserve AWS credits. The screenshots document the deployment before cleanup.

![Terraform destroy summary](evidence/destroy.png)

## Reproduce the deployment

Use Terraform 1.11 or newer and authenticated AWS credentials. The project needs a default VPC with subnets in multiple Availability Zones in Sydney. Running these commands can incur charges.

```sh
terraform init
terraform validate
export TF_VAR_db_password="Hs7$(openssl rand -hex 18)"
terraform plan -out=lab.tfplan
terraform apply lab.tfplan
terraform output
```

The password is an ephemeral input passed to the provider's write-only password argument. Keep the same shell open through cleanup. State, saved plans and local variable files are excluded from Git.

This database is disposable. The following command deletes it without a final snapshot.

```sh
terraform destroy
unset TF_VAR_db_password
```
