package io.github.patrickkelley.treesittergosu;

import io.github.treesitter.jtreesitter.Language;
import io.github.treesitter.jtreesitter.SymbolLookup;

import java.lang.foreign.Arena;
import java.nio.file.Path;

/** Native library loader for the Gosu tree-sitter grammars. */
public final class GosuLanguages {
    private GosuLanguages() {}

    /** Load the core Gosu language ("gs", "gsp", and "gsx"). */
    public static Language loadGosu() {
        return load("tree_sitter_gosu");
    }

    /** Load the Gosu templates language ("gst"). */
    public static Language loadTemplates() {
        return load("tree_sitter_gosu_templates");
    }

    private static Language load(String symbol) {
        Path library = NativeLibrary.find();
        Arena arena = Arena.ofAuto();
        SymbolLookup lookup = SymbolLookup.libraryLookup(library, arena);
        return Language.load(lookup, symbol);
    }
}
