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

class BindingTest {
    @Test
    void loadsAndParsesCoreGosu() {
        assertParses(GosuLanguages.loadGosu(), "class Foo {}\n");
    }

    @Test
    void loadsAndParsesTemplates() {
        assertParses(GosuLanguages.loadTemplates(), "Hello ${name}\n");
    }

    @Test
    void reusesNativeLibraryAndLanguages() {
        assertSame(NativeLibrary.find(), NativeLibrary.find());
        assertSame(GosuLanguages.loadGosu(), GosuLanguages.loadGosu());
        assertSame(GosuLanguages.loadTemplates(), GosuLanguages.loadTemplates());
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
