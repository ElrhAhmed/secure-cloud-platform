#!/usr/bin/env bash
set -euo pipefail

terraform fmt -check -recursive terraform
for script in scripts/*.sh application/*.tftpl; do
  bash -n "$script"
done
python3 -m py_compile application/*.py scripts/*.py
python3 scripts/test_application.py
python3 scripts/check_repository.py
