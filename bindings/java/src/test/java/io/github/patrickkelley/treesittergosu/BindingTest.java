package io.github.patrickkelley.treesittergosu;

import io.github.treesitter.jtreesitter.InputEncoding;
import io.github.treesitter.jtreesitter.Language;
import io.github.treesitter.jtreesitter.Node;
import io.github.treesitter.jtreesitter.Parser;
import io.github.treesitter.jtreesitter.Tree;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertFalse;

class BindingTest {
    @Test
    void loadsAndParsesCoreGosu() {
        assertParses(GosuLanguages.loadGosu(), "class Foo {}\n");
    }

    @Test
    void loadsAndParsesTemplates() {
        assertParses(GosuLanguages.loadTemplates(), "Hello ${name}\n");
    }

    private static void assertParses(Language language, String source) {
        try (Parser parser = new Parser(language);
             Tree tree = parser.parse(source, InputEncoding.UTF_8).orElseThrow()) {
            Node root = tree.getRootNode();
            assertFalse(root.hasError(), root.toString());
        }
    }
}
