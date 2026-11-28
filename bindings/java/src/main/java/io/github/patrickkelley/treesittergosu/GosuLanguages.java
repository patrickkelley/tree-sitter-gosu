package io.github.patrickkelley.treesittergosu;

import io.github.treesitter.jtreesitter.Language;
import io.github.treesitter.jtreesitter.SymbolLookup;

import java.lang.foreign.Arena;
import java.nio.file.Path;

/** Native library loader for the Gosu and Gosu templates grammars. */
public final class GosuLanguages {
    private static final Arena ARENA = Arena.ofAuto();

    private GosuLanguages() {}

    /** Load the core Gosu language for .gs, .gsp, and .gsx files. */
    public static Language loadGosu() {
        return load("tree_sitter_gosu");
    }

    /** Load the Gosu templates language for .gst files. */
    public static Language loadTemplates() {
        return load("tree_sitter_gosu_templates");
    }

    private static Language load(String symbol) {
        Path library = NativeLibrary.find();
        SymbolLookup lookup = SymbolLookup.libraryLookup(library, ARENA);
        return Language.load(lookup, symbol);
    }
}
