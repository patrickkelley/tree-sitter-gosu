package io.github.patrickkelley.treesittergosu;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.Locale;

final class NativeLibrary {
    private static Path library;

    private NativeLibrary() {}

    static synchronized Path find() {
        if (library == null) {
            library = extract(resourceName());
        }
        return library;
    }

    static String resourceName() {
        return resourceName(System.getProperty("os.name"), System.getProperty("os.arch"));
    }

    static String resourceName(String osName, String osArch) {
        String os = osName.toLowerCase(Locale.ROOT);
        String arch = normalizeArch(osArch);
        if (os.contains("mac")) {
            return "/native/macos-" + arch + "/libtreesitter_gosu.dylib";
        } else if (os.contains("win")) {
            return "/native/windows-" + arch + "/treesitter_gosu.dll";
        } else {
            return "/native/linux-" + arch + "/libtreesitter_gosu.so";
        }
    }

    private static String normalizeArch(String osArch) {
        String arch = osArch.toLowerCase(Locale.ROOT);
        return switch (arch) {
            case "amd64", "x86_64" -> "x86_64";
            case "aarch64", "arm64" -> "aarch64";
            default -> arch;
        };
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
