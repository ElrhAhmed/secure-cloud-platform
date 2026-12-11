"""Check local Markdown references and flag sensitive artifacts in Git's candidate set."""

import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FORBIDDEN_NAMES = {
    "credentials", ".env", "terraform.rc", ".terraformrc", "crash.log",
    "AGENTS.md", "CDC.md", "PROJECT_STATE.md", "IMPLEMENTATION_SPEC.md",
    "IMPLEMENTATION_REPORT.md", "INTERVIEW_GUIDE.md", "CLOUD_PLATFORM_TUTOR_SKILLS.md",
}
FORBIDDEN_SUFFIXES = (".tfplan", ".plan", ".tfvars", ".tfvars.json", ".tfbackend",
                      ".pem", ".key", ".p12", ".pfx")
SECRET_MARKERS = re.compile(
    r"(?m)^[ \t]*-----BEGIN (?:[A-Z]+ )?PRIVATE KEY-----|"
    r"\b(?:AKIA|ASIA)[A-Z0-9]{16}\b|"
    r"(?i:^[ \t]*(?:AWS_SECRET_ACCESS_KEY|aws_session_token)[ \t]*=[ \t]*[A-Za-z0-9/+]{20,})"
)
MARKDOWN_LINK = re.compile(r"!?\[[^\]\n]+\]\(([^\s)]+)\)")
TEXT_SUFFIXES = {".md", ".tf", ".hcl", ".tfbackend.example", ".sh", ".tftpl", ".py",
                 ".service", ".yml", ".yaml", ".json", ".txt", ".mmd", ".svg"}


def main():
    output = subprocess.check_output(
        ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"], cwd=ROOT
    )
    failures = []
    paths = sorted(set(output.decode().rstrip("\0").split("\0")))
    for relative in paths:
        path = ROOT / relative
        if not path.is_file():
            continue
        if (
            any(part in {".aws", ".terraform"} for part in path.relative_to(ROOT).parts)
            or path.name in FORBIDDEN_NAMES or path.name.endswith(FORBIDDEN_SUFFIXES)
            or ".tfstate" in path.name
            or (path.name.startswith(".env.") and path.name != ".env.example")
        ):
            failures.append(f"Sensitive artifact path: {relative}")
            continue
        if path.suffix not in TEXT_SUFFIXES and not path.name.endswith(".tfbackend.example"):
            continue
        body = path.read_text(encoding="utf-8")
        if SECRET_MARKERS.search(body):
            failures.append(f"Credential-like content: {relative}")
        if path.suffix == ".md":
            body = re.sub(r"```.*?```", "", body, flags=re.DOTALL)
            for match in MARKDOWN_LINK.finditer(body):
                target = match.group(1).split("#", 1)[0]
                if target and ":" not in target and not (path.parent / target).exists():
                    failures.append(f"Broken local link in {relative}: {target}")
    readme = (ROOT / "README.md").read_text()
    diagram = (ROOT / "diagrams/architecture-terraform.mmd").read_text().strip()
    if f"```mermaid\n{diagram}\n```" not in readme:
        failures.append("README diagram differs from the maintained Mermaid source")
    if failures:
        raise SystemExit("\n".join(failures))
    print("Repository paths, credential patterns and local Markdown destinations passed.")


if __name__ == "__main__":
    main()
