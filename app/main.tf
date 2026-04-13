terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

resource "aws_security_group" "rds_sg" {
  name = "habit-db-sg"

  ingress {
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_db_instance" "habit_db" {
  identifier = "habit-app-db"

  vpc_security_group_ids = [aws_security_group.rds_sg.id]

  engine         = "postgres"
  engine_version = "17.6-R2"

  instance_class = "db.t3.micro"

  allocated_storage = 20

  db_name  =   "habitdb"
  username = "admin"
  password = "admin"

  skip_final_snapshot = true

  publicly_accessible = true

  backup_retention_period = 0
}

resource "aws_elastic_beanstalk_application" "backend_app" {
  name        = "habit-backend"
  description = "Backend API"
}

resource "aws_elastic_beanstalk_environment" "backend_env" {
  name        = "habit-backend-env"
  application = aws_elastic_beanstalk_application.backend_app.name

  solution_stack_name = "64bit Amazon Linux 2 v4.8.0 running Docker"

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "SPRING_PROFILES_ACTIVE"
    value     = "prod"
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "DB_URL"
    value     = "jdbc:postgresql://YOUR_RDS_ENDPOINT:5432/habitdb"
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "DB_USERNAME"
    value     = "admin"
  }

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "DB_PASSWORD"
    value     = "your-password"
  }
}

resource "aws_elastic_beanstalk_application_version" "backend_version" {
  name        = "backend-v1"
  application = aws_elastic_beanstalk_application.backend_app.name

  bucket = "habit-app-storage-unique-123456"
  key    = "backend.zip"
}

resource "aws_elastic_beanstalk_application" "frontend_app" {
  name        = "habit-frontend"
  description = "React frontend"
}

resource "aws_elastic_beanstalk_environment" "frontend_env" {
  name                = "habit-frontend-env"
  application         = aws_elastic_beanstalk_application.frontend_app.name

  solution_stack_name = "64bit Amazon Linux 2 v4.8.0 running Docker"

  setting {
    namespace = "aws:elasticbeanstalk:application:environment"
    name      = "VITE_API_URL"
    value     = aws_elastic_beanstalk_environment.backend_env.endpoint_url
  }
}

resource "aws_elastic_beanstalk_application_version" "frontend_version" {
  name        = "frontend-v1"
  application = aws_elastic_beanstalk_application.frontend_app.name

  bucket = "habit-app-storage-unique-123456"
  key    = "frontend.zip"
}
