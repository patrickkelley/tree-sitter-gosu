package io.github.patrickkelley.treesittergosu;

import io.github.treesitter.jtreesitter.InputEncoding;
import io.github.treesitter.jtreesitter.Language;
import io.github.treesitter.jtreesitter.Node;
import io.github.treesitter.jtreesitter.Parser;
import io.github.treesitter.jtreesitter.Tree;

/** Demonstrates loading both Gosu grammars and confirming successful parses. */
public final class Example {
    public static void main(String[] args) {
        parseCore();
        parseTemplate();
    }

    static void parseCore() {
        parse(GosuLanguages.loadGosu(), "class Foo {}\n");
    }

    static void parseTemplate() {
        parse(GosuLanguages.loadTemplates(), "Hello ${name}\n");
    }

    private static void parse(Language language, String source) {
        try (Parser parser = new Parser(language);
             Tree tree = parser.parse(source, InputEncoding.UTF_8).orElseThrow()) {
            Node root = tree.getRootNode();
            if (root.hasError()) {
                throw new AssertionError("Unexpected parse error: " + root);
            }
            System.out.println(root.getType());
        }
    }
}
