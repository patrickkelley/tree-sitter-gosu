package io.github.patrickkelley.treesittergosu;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;

final class NativeLibrary {
    private static Path library;

    private NativeLibrary() {}

    static synchronized Path find() {
        if (library == null) {
            library = extract();
        }
        return library;
    }

    private static Path extract() {
        String os = System.getProperty("os.name").toLowerCase();
        String resourceName;
        if (os.contains("mac")) {
            resourceName = "/native/libtreesitter_gosu.dylib";
        } else if (os.contains("win")) {
            resourceName = "/native/treesitter_gosu.dll";
        } else {
            resourceName = "/native/libtreesitter_gosu.so";
        }

        try (InputStream input = NativeLibrary.class.getResourceAsStream(resourceName)) {
            if (input == null) {
                throw new IllegalStateException("Native Gosu library not found: " + resourceName
                        + ". Run mvn generate-resources first.");
            }
            String suffix = resourceName.substring(resourceName.lastIndexOf('.'));
            Path temp = Files.createTempFile("treesitter-gosu-", suffix);
            temp.toFile().deleteOnExit();
            Files.copy(input, temp, StandardCopyOption.REPLACE_EXISTING);
            return temp;
        } catch (IOException exception) {
            throw new IllegalStateException("Unable to unpack the native Gosu library", exception);
        }
    }
}
