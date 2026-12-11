#!/usr/bin/env bash
set -euo pipefail

TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$TEST_DIR/../../../../.." && pwd)

case "$(uname -s)" in
  MINGW*|MSYS*)
    if command -v cygpath >/dev/null 2>&1; then
      REPO_ROOT=$(cygpath -w "$REPO_ROOT")
    fi
    ;;
esac

PYTHON=""
for candidate in python3 python; do
  if command -v "$candidate" >/dev/null 2>&1 && "$candidate" -c 'import sys' >/dev/null 2>&1; then
    PYTHON="$candidate"
    break
  fi
done
if [[ -z "$PYTHON" ]]; then
  echo "FAIL: python3 or python is required" >&2
  exit 1
fi

REPO_ROOT="$REPO_ROOT" "$PYTHON" -W error - <<'PY'
import os
import pathlib
import re
import sys
import xml.etree.ElementTree as ET

root = pathlib.Path(os.environ["REPO_ROOT"])
pom_path = root / "bindings/java/pom.xml"
readme_path = root / "bindings/java/README.md"
ci_path = root / ".github/workflows/ci.yml"

failures = []

def check(condition, message):
    if not condition:
        failures.append(message)

ns = {"m": "http://maven.apache.org/POM/4.0.0"}
pom_text = pom_path.read_text(encoding="utf-8")
pom = ET.parse(pom_path).getroot()

def is_junit(dependency):
    return (
        dependency.findtext("m:groupId", namespaces=ns) == "org.junit.jupiter"
        and dependency.findtext("m:artifactId", namespaces=ns) == "junit-jupiter"
    )

top_dependencies = pom.find("m:dependencies", ns)
check(top_dependencies is not None, "pom.xml should have a top-level dependencies section")
direct_junit = [
    dependency
    for dependency in (
        top_dependencies.findall("m:dependency", ns)
        if top_dependencies is not None
        else []
    )
    if is_junit(dependency)
]
check(bool(direct_junit), "junit-jupiter should be a direct dependency")
if direct_junit:
    check(
        direct_junit[0].findtext("m:scope", namespaces=ns) == "test",
        "junit-jupiter should use test scope",
    )

profile_junit = [
    dependency
    for dependency in pom.findall("m:profiles/m:profile/m:dependencies/m:dependency", ns)
    if is_junit(dependency)
]
check(not profile_junit, "junit-jupiter should not be profile-only")

compiler_plugins = [
    plugin
    for plugin in pom.findall("m:build/m:plugins/m:plugin", ns)
    if plugin.findtext("m:artifactId", namespaces=ns) == "maven-compiler-plugin"
]
check(bool(compiler_plugins), "pom.xml should pin maven-compiler-plugin")
if compiler_plugins:
    compiler_version = compiler_plugins[0].findtext("m:version", namespaces=ns) or ""
    check(
        bool(compiler_version.strip()),
        "maven-compiler-plugin should specify an explicit version",
    )

readme = readme_path.read_text(encoding="utf-8")
check("-Ptest" not in readme, "README build command should not require a test profile")
check(
    "Tree-sitter shared library" in readme,
    "README should document the jtreesitter tree-sitter shared library requirement",
)
check(
    bool(re.search(r"Tree-sitter shared library.*0\.27", readme)),
    "README should document the tree-sitter 0.27.x shared library version requirement",
)
check(
    "LD_LIBRARY_PATH" in readme,
    "README should explain LD_LIBRARY_PATH for Linux library discovery",
)
check(
    "--enable-native-access=ALL-UNNAMED" in readme,
    "README should document --enable-native-access=ALL-UNNAMED for consumers",
)
check(
    "native/<os>-<arch>/" in readme,
    "README should document the OS/architecture-scoped native resource layout",
)
check(
    "MSYS2 MinGW-w64" in readme,
    "README should document the Windows MSYS2 MinGW-w64 / bash build requirement",
)

check(
    "--enable-native-access=ALL-UNNAMED" in pom_text,
    "POM should enable native access for the JDK FFM API",
)

ci = ci_path.read_text(encoding="utf-8")

def job_block(name):
    match = re.search(rf"(?ms)^  {re.escape(name)}:\s*$(.*?)(?=^  [a-zA-Z0-9_-]+:\s*$|\Z)", ci)
    return match.group(1) if match else ""

rust_job = job_block("rust")
check(bool(rust_job), "CI should define a rust job")
for runner in ("ubuntu-latest", "macos-latest", "windows-latest"):
    check(runner in rust_job, f"Rust CI job matrix should include {runner}")
check(
    bool(re.search(r"runs-on:\s*\$\{\{\s*matrix\.os\s*\}\}", rust_job)),
    "Rust CI job should run on matrix.os",
)

java_job = job_block("java")
check(bool(java_job), "CI should define a java job")
for runner in ("ubuntu-latest", "macos-latest", "windows-latest"):
    check(runner in java_job, f"Java CI job matrix should include {runner}")
check(
    bool(re.search(r"runs-on:\s*\$\{\{\s*matrix\.os\s*\}\}", java_job)),
    "Java CI job should run on matrix.os",
)
check("actions/setup-java@v4" in java_job, "Java CI job should use actions/setup-java@v4")
check(
    bool(re.search(r"java-version:\s*['\"]?23\s*['\"]?", java_job)),
    "Java CI job should configure JDK 23",
)
check(
    "tree-sitter/setup-action/lib@v2" in java_job,
    "Java CI job should install the tree-sitter runtime via tree-sitter/setup-action/lib@v2",
)
check(
    bool(re.search(r"tree-sitter-ref:\s*['\"]?v0\.27\.", java_job)),
    "Java CI job should install tree-sitter v0.27.x to match jtreesitter 0.27.0",
)
check(
    "msys2/setup-msys2@v2" in java_job,
    "Java CI job should configure MSYS2 on Windows for bash and MinGW-w64 cc",
)
check("bindings/java" in java_job, "Java CI job should enter bindings/java")
check(
    bool(re.search(r"mvn\s+.*\btest\b", java_job)),
    "Java CI job should run Maven tests",
)

test_step = re.search(
    r"(?ms)^      - name: Test Java binding\s*$(.*?)(?=^      - |\Z)", java_job
)
check(test_step is not None, "CI should define a Test Java binding step")
test_step_text = test_step.group(1) if test_step else ""
check(
    "LD_LIBRARY_PATH" in test_step_text,
    "Maven test step should configure LD_LIBRARY_PATH for Linux libtree-sitter",
)
check(
    "DYLD_LIBRARY_PATH" in test_step_text,
    "Maven test step should pass DYLD_LIBRARY_PATH inline for macOS libtree-sitter",
)

if failures:
    for failure in failures:
        print(f"FAIL: {failure}", file=sys.stderr)
    raise SystemExit(1)

print("PASS: Maven, README, and CI configure Java tests in the default lifecycle")
PY
