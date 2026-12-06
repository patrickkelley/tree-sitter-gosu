#!/usr/bin/env bash
set -euo pipefail

TEST_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(cd -- "$TEST_DIR/../../../../.." && pwd)

REPO_ROOT="$REPO_ROOT" python3 -W error - <<'PY'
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
    "--enable-native-access=ALL-UNNAMED" in pom_text,
    "POM should enable native access for the JDK FFM API",
)

ci = ci_path.read_text(encoding="utf-8")
check("libtree-sitter.so" in ci, "Java CI job should build the tree-sitter shared library")
check(
    bool(re.search(r"tree-sitter/archive/refs/tags/v0\.27\.", ci)),
    "Java CI job should build tree-sitter v0.27.x to match jtreesitter 0.27.0",
)

test_step = re.search(
    r"(?ms)^      - name: Test Java binding\s*$(.*?)(?=^      - |\Z)", ci
)
check(test_step is not None, "CI should define a Test Java binding step")
test_step_text = test_step.group(1) if test_step else ""
check(
    "LD_LIBRARY_PATH" in test_step_text,
    "Maven test step should export LD_LIBRARY_PATH for libtree-sitter",
)
check(bool(re.search(r"(?m)^  java:\s*$", ci)), "CI should define a java job")
check("actions/setup-java@v4" in ci, "Java CI job should use actions/setup-java@v4")
check(
    bool(re.search(r"java-version:\s*['\"]?23\s*['\"]?", ci)),
    "Java CI job should configure JDK 23",
)
check("bindings/java" in ci, "Java CI job should enter bindings/java")
check(
    bool(re.search(r"mvn\s+.*\btest\b", ci)),
    "Java CI job should run Maven tests",
)

if failures:
    for failure in failures:
        print(f"FAIL: {failure}", file=sys.stderr)
    raise SystemExit(1)

print("PASS: Maven, README, and CI configure Java tests in the default lifecycle")
PY
