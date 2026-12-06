# Tree-sitter Gosu bindings for Java

The Java binding exposes native Gosu grammars to
[`io.github.tree-sitter:jtreesitter`](https://central.sonatype.com/artifact/io.github.tree-sitter/jtreesitter).
It provides both `tree_sitter_gosu` (core `.gs`, `.gsp`, `.gsx`) and
`tree_sitter_gosu_templates` (`.gst`).

## Requirements

- JDK 23 or newer
- GCC or Clang (`cc` on `PATH`, or set `CC`) and Maven
- Tree-sitter shared library 0.27.x (`libtree-sitter.so`, `libtree-sitter.dylib`,
  or `tree-sitter.dll`, matching `jtreesitter` 0.27.0) on the OS library search
  path. On Linux, add its directory to `LD_LIBRARY_PATH` when it is not in a
  default loader path.
- Linux, macOS, or Windows (using MSYS2 MinGW-w64 or Git Bash with a MinGW-w64
  compiler and `bash` on `PATH`; Cygwin toolchains and WSL `bash.exe` are not
  supported for native Windows builds)

## Build

```bash
cd bindings/java
mvn test
```

The native build script compiles the core and templates parsers into
`target/native/<os>-<arch>/` for the build host's platform and packages the
library under `native/<os>-<arch>/` in the JAR. Locally built JARs contain only
the host OS/architecture binary.

## Dependency

Until this binding is published, depend on the repository checkout. After
publishing, add:

```xml
<dependency>
  <groupId>io.github.patrickkelley</groupId>
  <artifactId>tree-sitter-gosu-java</artifactId>
  <version>0.1.4</version>
</dependency>
<dependency>
  <groupId>io.github.tree-sitter</groupId>
  <artifactId>jtreesitter</artifactId>
  <version>0.27.0</version>
</dependency>
```

## Usage

```java
import io.github.patrickkelley.treesittergosu.GosuLanguages;
import io.github.treesitter.jtreesitter.*;

Language gosu = GosuLanguages.loadGosu();
try (Parser parser = new Parser(gosu);
     Tree tree = parser.parse("class Foo {}\n", InputEncoding.UTF_8).orElseThrow()) {
    Node root = tree.getRootNode();
    if (root.hasError()) {
        throw new AssertionError("Gosu parse contains errors");
    }
    System.out.println(root.getType());
}

Language templates = GosuLanguages.loadTemplates();
try (Parser parser = new Parser(templates);
     Tree tree = parser.parse("Hello ${name}\n", InputEncoding.UTF_8).orElseThrow()) {
    if (tree.getRootNode().hasError()) {
        throw new AssertionError("Template parse contains errors");
    }
}
```

Run `Example.main()` for the basic demonstration.

`jtreesitter` uses the JDK Foreign Function and Memory API, so applications must
enable native access:

```bash
java --enable-native-access=ALL-UNNAMED ...
```
