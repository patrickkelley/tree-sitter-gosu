package io.github.patrickkelley.treesittergosu;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;

final class NativeLibrary {
    static Path find() {
        String resourceName;
        String os = System.getProperty("os.name").toLowerCase();
        if (os.contains("mac")) resourceName = "/native/libtreesitter_gosu.dylib";
        else if (os.contains("win")) resourceName = "/native/treesitter_gosu.dll";
        else resourceName = "/native/libtreesitter_gosu.so";

        try (InputStream input = NativeLibrary.class.getResourceAsStream(resourceName)) {
            if (input == null) {
                throw new IllegalStateException("Native Gosu library not found: " + resourceName
                        + ". Run mvn compile first.");
            }
            Path temp = Files.createTempFile("treesitter-gosu-", suffix(resourceName));
            temp.toFile().deleteOnExit();
            Files.copy(input, temp, StandardCopyOption.REPLACE_EXISTING);
            return temp;
        } catch (IOException exception) {
            throw new IllegalStateException("Unable to unpack the native Gosu library", exception);
        }
    }

    private static String suffix(String name) {
        int dot = name.lastIndexOf('.');
        return dot >= 0 ? name.substring(dot) : "";
    }
}
