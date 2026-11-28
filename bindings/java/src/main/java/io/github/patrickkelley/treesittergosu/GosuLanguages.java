package io.github.patrickkelley.treesittergosu;

import io.github.treesitter.jtreesitter.Language;

import java.lang.foreign.Arena;
import java.lang.foreign.SymbolLookup;
import java.nio.file.Path;

/** Native library loader for the Gosu and Gosu templates grammars. */
public final class GosuLanguages {
    private static final Arena ARENA = Arena.ofAuto();
    private static final Language GOSU = load("tree_sitter_gosu");
    private static final Language TEMPLATES = load("tree_sitter_gosu_templates");

    private GosuLanguages() {}

    /** Load the core Gosu language for .gs, .gsp, and .gsx files. */
    public static Language loadGosu() {
        return GOSU;
    }

    /** Load the Gosu templates language for .gst files. */
    public static Language loadTemplates() {
        return TEMPLATES;
    }

    private static Language load(String symbol) {
        Path library = NativeLibrary.find();
        SymbolLookup lookup = SymbolLookup.libraryLookup(library, ARENA);
        return Language.load(lookup, symbol);
    }
}
