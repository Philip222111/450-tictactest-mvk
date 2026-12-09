variable "aws_region" {
  description = "Im Learner Lab freigegebene AWS-Region."
  type        = string
  default     = "eu-central-1"
}

variable "ami_id" {
  description = "Festgelegtes Amazon-Linux-2023-x86_64-Image in der Zielregion; bestehende Instanz beibehalten."
  type        = string
  validation {
    condition     = can(regex("^ami-[0-9a-f]{8}([0-9a-f]{9})?$", var.ami_id))
    error_message = "Eine gueltige, explizite AMI-ID ist erforderlich."
  }
}

variable "instance_type" {
  description = "Kleiner x86_64-Instanztyp des Learner Labs."
  type        = string
  default     = "t2.micro"
  validation {
    condition     = contains(["t2.micro", "t3.micro"], var.instance_type)
    error_message = "Bitte t2.micro oder t3.micro verwenden."
  }
}

variable "subnet_id" {
  description = "Optionales vorhandenes oeffentliches Subnetz; null sucht ein Default-Subnetz."
  type        = string
  default     = null
  nullable    = true
}

variable "web_allowed_cidrs" {
  description = "IPv4-Netze fuer die Web-Konsole."
  type        = list(string)
  default     = ["0.0.0.0/0"]
  validation {
    condition     = alltrue([for cidr in var.web_allowed_cidrs : can(cidrnetmask(cidr))])
    error_message = "Gueltige IPv4-CIDRs erforderlich."
  }
}
