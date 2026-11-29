# Day 10 — Private data and S3 storage security

Lab date: 2026-11-21. Retrospective documentation: 2026-11-29.
Status: practiced; S3 behavior learner-confirmed, remaining acceptance evidence pending.

## Requirement and design
The database should be private and accessible only through the application path. Object storage must deny unintended public access, encrypt stored data and authorize only necessary operations. The private data-layer exercise used application-to-database security-group reasoning; no persistent RDS deployment is established by the available record.

## S3 lab
The learner reported creating a bucket, uploading a one-line test file, attempting anonymous access via the object link (denied), verifying encryption, and successfully downloading and reading the file with authorized access. Bucket namespace, ACLs and bucket-key concepts were discussed. Exact selected settings and encryption type are not retained.

## Verification gaps
Confirm Block Public Access settings, encryption type and private database reachability/denial evidence. Anonymous denial alone does not prove every public-access configuration is safe. No screenshots or command outputs are claimed here.

## Cost and cleanup
The learner chose to retain the small test object for subsequent learning. Current bucket contents, storage class, request charges and EC2/EBS inventory are unverified. Use non-sensitive test data only.
