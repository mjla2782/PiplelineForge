output "autoscaling_group_name" {
  description = "The name of the Auto Scaling Group"
  value       = aws_autoscaling_group.this.name
}

output "autoscaling_group_arn" {
  description = "The ARN of the Auto Scaling Group"
  value       = aws_autoscaling_group.this.arn
}

output "launch_template_id" {
  description = "The ID of the launch template"
  value       = aws_launch_template.this.id
}

output "launch_template_latest_version" {
  description = "The latest version of the launch template"
  value       = aws_launch_template.this.latest_version
}

output "security_group_id" {
  description = "The ID of the security group (if created)"
  value       = var.create_security_group ? aws_security_group.instance[0].id : null
}

output "instance_security_group_ids" {
  description = "List of security group IDs attached to instances"
  value = var.create_security_group
    ? [aws_security_group.instance[0].id]
    : var.security_group_ids
}
