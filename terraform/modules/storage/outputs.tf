output "bucket" {
  description = "Private bucket containing the diagnostic fixture."
  value       = aws_s3_bucket.app.id
}

output "sample_key" {
  description = "Key of the single authorized fixture."
  value       = aws_s3_object.sample.key
}

output "sample_arn" {
  description = "Exact object ARN for identity and endpoint policies."
  value       = "${aws_s3_bucket.app.arn}/${aws_s3_object.sample.key}"
}

output "bucket_arn" {
  description = "ARN of the application bucket for the gateway endpoint policy."
  value       = aws_s3_bucket.app.arn
}
