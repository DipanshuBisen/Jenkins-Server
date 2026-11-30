variable "environment" {
  description = "environment for the jenkins infra"
  type = string
  default = "jenkins-infra"
}

variable "AWS-Region" {
   description = "AWS deafult region name "
   type = string
   default = "ap-south-1"
}

variable "jenkins-vpc-cidr" {
  description = "CIDR for the jenkins server"
  type = string
  default = "192.167.0.0/16"
}

variable "jenkins-subnet-cidr" {
  description = "CIDR block for the public subnet"
  type = string
  default = "192.167.1.0/24"
}

variable "jenkins-az" {
  description = "Availability zone for the subnet"
  type = string
  default = "ap-south-1a"
}