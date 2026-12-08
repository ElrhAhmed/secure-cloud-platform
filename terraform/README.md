# Terraform implementation

Status: scaffold only. No deployable resources yet.

Each module exposes a documented interface (inputs/outputs); environment roots compose modules and own provider/backend configuration. DEV is deployed first; staging/prod plans are later validated separately. Never share state between environments. Start with local disposable state only if appropriate, then design an encrypted remote backend and locking before shared use. Bootstrap is isolated from workload state.

Do not run apply on this scaffold. Pin supported Terraform/provider versions during foundation implementation and commit generated lock files. Authentication uses approved temporary credentials, never embedded keys. Sensitive Terraform values can still enter state; avoid passing secret values through Terraform where practical.
