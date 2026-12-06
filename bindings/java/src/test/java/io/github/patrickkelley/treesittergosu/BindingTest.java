package io.github.patrickkelley.treesittergosu;

import io.github.treesitter.jtreesitter.InputEncoding;
import io.github.treesitter.jtreesitter.Language;
import io.github.treesitter.jtreesitter.Node;
import io.github.treesitter.jtreesitter.Parser;
import io.github.treesitter.jtreesitter.Query;
import io.github.treesitter.jtreesitter.Tree;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertSame;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertTrue;

class BindingTest {
    @Test
    void loadsAndParsesCoreGosu() {
        assertParses(GosuLanguages.loadGosu(), "class Foo {}\n");
    }

    @Test
    void exercisesCoreExternalScanner() {
        assertParses(GosuLanguages.loadGosu(), "var x = 100000.\nvar r = 0..5\n");
    }

    @Test
    void loadsAndParsesTemplates() {
        assertParses(GosuLanguages.loadTemplates(), "Hello ${name}\n");
    }

    @Test
    void scopesNativeResourceNameByOsAndArch() {
        assertEquals(
                "/native/linux-x86_64/libtreesitter_gosu.so",
                NativeLibrary.resourceName("Linux", "amd64"));
        assertEquals(
                "/native/linux-aarch64/libtreesitter_gosu.so",
                NativeLibrary.resourceName("Linux", "aarch64"));
        assertEquals(
                "/native/macos-aarch64/libtreesitter_gosu.dylib",
                NativeLibrary.resourceName("Mac OS X", "arm64"));
        assertEquals(
                "/native/macos-x86_64/libtreesitter_gosu.dylib",
                NativeLibrary.resourceName("Mac OS X", "x86_64"));
        assertEquals(
                "/native/windows-x86_64/treesitter_gosu.dll",
                NativeLibrary.resourceName("Windows 11", "amd64"));
    }

    @Test
    void reusesNativeLibraryAndLanguages() {
        assertSame(NativeLibrary.find(), NativeLibrary.find());
        assertSame(GosuLanguages.symbolLookup(), GosuLanguages.symbolLookup());
        assertSame(GosuLanguages.loadGosu(), GosuLanguages.loadGosu());
        assertSame(GosuLanguages.loadTemplates(), GosuLanguages.loadTemplates());
    }

    @Test
    void missingNativeLibrarySuggestsProcessResources() {
        IllegalStateException exception = assertThrows(
                IllegalStateException.class,
                () -> NativeLibrary.extract("/native/missing.so"));
        assertTrue(
                exception.getMessage().contains("mvn process-resources"),
                exception.getMessage());
    }

    @Test
    void supportsTreeSitter027QueryApi() {
        try (Query query = new Query(GosuLanguages.loadGosu(), "(line_comment) @comment");
             Query cloned = query.clone()) {
            assertEquals(1, cloned.getPatternCount());
        }
    }

    private static void assertParses(Language language, String source) {
        try (Parser parser = new Parser(language);
             Tree tree = parser.parse(source, InputEncoding.UTF_8).orElseThrow()) {
            Node root = tree.getRootNode();
            assertFalse(root.hasError(), root.toString());
        }
    }
}
