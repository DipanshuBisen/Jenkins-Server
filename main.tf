#Terraform code to create the jenkins server
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.40.0"
    }
  }
  backend "s3" {
    bucket = "dipanshu-7ea935fdf4424ea3"
    key = "jenkins/terraform.tfstate"
    region = "ap-south-1"
  }
}
provider "aws" {
  region = var.AWS-Region
}

#VPC creation for the Jenkins Server
resource "aws_vpc" "jenkins-vpc" {
  cidr_block           = var.jenkins-vpc-cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    name        = "${var.environment}-vpc"
    environment = var.environment
  }
}

#Internet Gateway 
resource "aws_internet_gateway" "jenkins-igw" {
  vpc_id = aws_vpc.jenkins-vpc.id

  tags = {
    name        = "${var.environment}-igw"
    environment = var.environment
  }
}

#subnet for jenkins server
resource "aws_subnet" "jenkins-public" {
  vpc_id            = aws_vpc.jenkins-vpc.id
  cidr_block        = var.jenkins-subnet-cidr
  availability_zone = var.jenkins-az

  map_public_ip_on_launch = true

  tags = {
    name        = "${var.environment}-public"
    environment = var.environment
  }
}

#Route table for public subnet
resource "aws_route_table" "jenkins-rt" {
  vpc_id = aws_vpc.jenkins-vpc.id

  route = {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.id
  }

  tags = {
    name = "${var.environment}-public-rt"
    environment = var.environment
  }
}

#Route table association 
resource "aws_route_table_association" "jenkins-rt" {
  subnet_id = aws_subnet.jenkins-public.id
  route_table_id = aws_route_table.jenkins-rt.id
}

#Security Group for jenkins EC2 
resource "aws_security_group" "jenkins-sg" {
  description = "Security group for jenkins ec2"
  name = "${var.environment}-sg"

  vpc_id = aws_vpc.jenkins-vpc.id

  ingress {
    from_port = 80
    to_port = 80
    protocol = "tcp"
    cidr_blocks = [ "0.0.0.0/0" ]
  }

  ingress {
    from_port = 8080
    to_port = 8080
    protocol = "tcp"
    cidr_blocks = [ "0.0.0.0/0" ]
  }
  egress{
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = [ "0.0.0.0/0" ]
  }

  tags = {
    Name = "${var.environment}-sg"
    Environment = var.environment
  }
}

#EC2 instance for Jenkins

#EC2 Instance for the Controller
resource "aws_instance" "jenkins_ec2" {
    ami = "ami-01a00762f46d584a1"
    instance_type = "t3.micro"
    subnet_id = aws_subnet.jenkins-public.id
    associate_public_ip_address = true

    user_data = file("${path.module}/user_data.sh")
    
    iam_instance_profile = aws_iam_instance_profile.jenkins_profile.name

    vpc_security_group_ids = aws_security_group.jenkins-sg.id

    tags = {
      Name = "${var.environment}-jenkins-ec2"
      Environment = var.environment
    }
}

#EC2 instance for the Agent
resource "aws_instance" "jenkins_ec2_agent" {
  ami = "ami-01a00762f46d584a1"
  instance_type = "t3.micro"
  subnet_id = aws_subnet.jenkins-public.id

  tags = {
    Name = "${var.environment}-jenkins-ec2-agent"
    Environment = var.environment
  }
}

#SSH the EC2 instance and then take password from there

#Now creating iam role and policy so that jenkins can able to access the things inside aws.

#Jenkins IAM role 
resource "aws_iam_role" "jenkins_role" {
    name = "jenkins_role"

    assume_role_policy = jsonencode({
        Version = "2012-10-17"
        Statement = [{
            Effect = "Allow"

            principal = {
                Service = "ec2.amazonaws.com"
            }
            Action = "sts:AssumeRole"
        }]
    })
  
}


#Now give the policy
resource "aws_iam_policy" "jenkins_policy" {

  name = "jenkins-policy"

  policy = jsonencode({

    Version = "2012-10-17"

    Statement = [

      {
        Effect = "Allow"

        Action = [
          "*"
        ]

        Resource = "*"
      }

    ]
  })
}


#Attach policy to role
resource "aws_iam_role_policy_attachment" "jenkins_attachment" {

  role       = aws_iam_role.jenkins_role.name

  policy_arn = aws_iam_policy.jenkins_policy.arn

}

#attach instance profile
resource "aws_iam_instance_profile" "jenkins_profile" {

  name = "jenkins-instance-profile"

  role = aws_iam_role.jenkins_role.name

}

