package io.github.patrickkelley.treesittergosu;

import io.github.treesitter.jtreesitter.Language;

import java.lang.foreign.Arena;
import java.lang.foreign.SymbolLookup;

/** Native library loader for the Gosu and Gosu templates grammars. */
public final class GosuLanguages {
    private static final SymbolLookup LOOKUP =
            SymbolLookup.libraryLookup(NativeLibrary.find(), Arena.global());
    private static final Language GOSU = Language.load(LOOKUP, "tree_sitter_gosu");
    private static final Language TEMPLATES = Language.load(LOOKUP, "tree_sitter_gosu_templates");

    private GosuLanguages() {}

    /** Load the core Gosu language for .gs, .gsp, and .gsx files. */
    public static Language loadGosu() {
        return GOSU;
    }

    /** Load the Gosu templates language for .gst files. */
    public static Language loadTemplates() {
        return TEMPLATES;
    }

    static SymbolLookup symbolLookup() {
        return LOOKUP;
    }
}
