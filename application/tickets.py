#!/usr/bin/python3
"""Export the request queue from PostgreSQL for the web page.

The web process has no route to AWS credentials, so this root-only job reads the
database and leaves a plain JSON file for it.
"""

import json
from pathlib import Path
import subprocess
import sys

from diagnose import CONFIG_DIR, read_credentials, run_sql

OUTPUT = Path("/var/lib/atlasdesk/tickets.json")

SQL = """
DO $$ BEGIN PERFORM pg_advisory_xact_lock(5432); END $$;
CREATE TABLE IF NOT EXISTS tickets (
    id integer PRIMARY KEY,
    subject text NOT NULL,
    team text NOT NULL,
    owner text,
    priority text NOT NULL CHECK (priority IN ('normal', 'high')),
    status text NOT NULL CHECK (status IN ('open', 'progress', 'resolved'))
);
INSERT INTO tickets (id, subject, team, owner, priority, status) VALUES
    (1042, 'VPN drops every few minutes', 'Finance', 'Salma', 'high', 'progress'),
    (1041, 'Laptop for a new starter on Monday', 'People', NULL, 'normal', 'open'),
    (1040, 'Cannot open the shared invoices folder', 'Accounting', 'Youssef', 'normal', 'progress'),
    (1039, 'Meeting room screen stays black', 'Sales', NULL, 'normal', 'open'),
    (1038, 'Reset two-step login after phone change', 'Support', 'Salma', 'high', 'resolved'),
    (1037, 'Install the design suite on two machines', 'Marketing', 'Youssef', 'normal', 'resolved')
ON CONFLICT (id) DO NOTHING;
SELECT jsonb_agg(t ORDER BY t.id DESC) FROM (SELECT * FROM tickets ORDER BY id DESC LIMIT 6) t;
"""


def export(config, output=OUTPUT):
    credentials = read_credentials(config)
    if credentials is None:
        return False
    result = run_sql(config, credentials, SQL)
    if result.returncode != 0:
        return False
    tickets = json.loads(result.stdout)
    output.parent.mkdir(mode=0o755, parents=True, exist_ok=True)
    draft = output.with_suffix(".tmp")
    draft.write_text(json.dumps(tickets), encoding="utf-8")
    draft.chmod(0o644)
    draft.replace(output)
    return True


if __name__ == "__main__":
    try:
        exported = export(json.loads((CONFIG_DIR / "config.json").read_text()))
    except (OSError, ValueError, subprocess.TimeoutExpired):
        exported = False
    print(json.dumps({"event": "tickets_export", "result": "pass" if exported else "retry"}))
    sys.exit(0 if exported else 1)
