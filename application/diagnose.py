#!/usr/bin/python3
"""Run authenticated, read-only checks from an approved administrative session."""

import argparse
import json
import os
from pathlib import Path
import subprocess
import sys
import time

CONFIG_DIR = Path("/etc/atlasdesk")


def command(arguments, *, extra_env=None):
    # Use the instance profile even if the operator's session has credential variables.
    environment = {
        "PATH": "/usr/bin:/bin",
        "LC_ALL": "C",
        "AWS_CONFIG_FILE": "/dev/null",
        "AWS_SHARED_CREDENTIALS_FILE": "/dev/null",
        "AWS_MAX_ATTEMPTS": "2",
        "AWS_PAGER": "",
    }
    environment.update(extra_env or {})
    return subprocess.run(
        arguments, capture_output=True, text=True, timeout=20,
        env=environment, check=False,
    )


def aws(config, *arguments):
    return command([
        "aws", "--region", config["region"], "--cli-connect-timeout", "4",
        "--cli-read-timeout", "6", *arguments,
    ])


def check_s3(config):
    result = aws(config, "s3api", "get-object", "--bucket", config["bucket"],
                 "--key", config["key"], "/dev/null")
    return result.returncode == 0


def check_s3_deny(config):
    result = aws(config, "s3api", "list-objects-v2", "--bucket", config["bucket"],
                 "--max-keys", "1")
    return result.returncode != 0 and "AccessDenied" in result.stderr


def read_credentials(config):
    result = aws(config, "secretsmanager", "get-secret-value", "--secret-id",
                 config["diagnostic_secret_arn"], "--version-stage", "AWSCURRENT",
                 "--query", "SecretString", "--output", "text")
    if result.returncode != 0:
        return None
    try:
        secret = json.loads(result.stdout)
        username, password = secret["username"], secret["password"]
    except (ValueError, KeyError, TypeError):
        return None
    if not isinstance(username, str) or not isinstance(password, str):
        return None
    return username, password


def run_sql(config, credentials, sql):
    username, password = credentials
    return command(
        ["psql", "-X", "-w", "-Atq", "-v", "ON_ERROR_STOP=1", "-c", sql],
        extra_env={
            "PGHOST": config["db_hostname"],
            "PGPORT": "5432",
            "PGDATABASE": "atlasdesk",
            "PGUSER": username,
            "PGPASSWORD": password,
            "PGSSLMODE": "verify-full",
            "PGSSLROOTCERT": str(CONFIG_DIR / "rds-ca.pem"),
            "PGCONNECT_TIMEOUT": "5",
            "PGOPTIONS": "-c statement_timeout=5000",
        },
    )


def check_database(config):
    credentials = read_credentials(config)
    print(json.dumps({"check": "managed_secret", "result": "pass" if credentials else "retry"}), flush=True)
    if credentials is None:
        return False
    result = run_sql(config, credentials, "BEGIN READ ONLY; SELECT ssl FROM pg_stat_ssl "
                     "WHERE pid = pg_backend_pid(); COMMIT;")
    return result.returncode == 0 and result.stdout.strip() == "t"


def main():
    checks = {"s3": check_s3, "s3-deny": check_s3_deny, "database": check_database}
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("check", choices=checks)
    args = parser.parse_args()
    if os.geteuid() != 0:
        parser.error("requires an approved administrative session and sudo")
    config = json.loads((CONFIG_DIR / "config.json").read_text())
    if args.check == "database" and not config["diagnostic_secret_arn"]:
        print(json.dumps({"check": args.check, "result": "disabled"}))
        return 2

    for attempt in range(3):
        try:
            if checks[args.check](config):
                print(json.dumps({"check": args.check, "result": "pass"}))
                return 0
        except (subprocess.TimeoutExpired, OSError):
            pass
        if attempt < 2:
            time.sleep(2 ** attempt)
    print(json.dumps({"check": args.check, "result": "fail"}))
    return 1


if __name__ == "__main__":
    sys.exit(main())
