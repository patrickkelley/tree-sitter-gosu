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
            library = extract(resourceName());
        }
        return library;
    }

    private static String resourceName() {
        String os = System.getProperty("os.name").toLowerCase();
        if (os.contains("mac")) {
            return "/native/libtreesitter_gosu.dylib";
        } else if (os.contains("win")) {
            return "/native/treesitter_gosu.dll";
        } else {
            return "/native/libtreesitter_gosu.so";
        }
    }

    static Path extract(String resourceName) {
        try (InputStream input = NativeLibrary.class.getResourceAsStream(resourceName)) {
            if (input == null) {
                throw new IllegalStateException("Native Gosu library not found: " + resourceName
                        + ". Run mvn process-resources first.");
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
