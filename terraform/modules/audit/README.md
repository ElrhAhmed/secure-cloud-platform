# Audit module

Creates one multi-Region CloudTrail trail for management events, homed in the platform Region, and its dedicated log bucket. The bucket is private, uses SSE-S3, enforces bucket-owner object ownership, is versioned, blocks all public access, denies non-TLS requests and allows CloudTrail to write only under `AWSLogs/<account>/` for this trail's ARN. Log file validation is enabled. Data events, Insights, CloudWatch Logs delivery and SNS notifications are not configured because they are charged.

The trail is account-level. Enable it in one root only. A second trail recording the same management events is a paid copy. See [ADR-016](../../../docs/adr/ADR-016-cloudtrail-management-events.md).
