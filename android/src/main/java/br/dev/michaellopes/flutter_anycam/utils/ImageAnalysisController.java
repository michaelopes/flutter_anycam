package br.dev.michaellopes.flutter_anycam.utils;

import java.util.concurrent.atomic.AtomicBoolean;

/**
 * Process-wide gate for widget/TF frame delivery. Preview and WebRTC/raw sinks stay active.
 */
public final class ImageAnalysisController {

    private static final AtomicBoolean RUNNING = new AtomicBoolean(true);

    private ImageAnalysisController() {
    }

    public static boolean isRunning() {
        return RUNNING.get();
    }

    public static void start() {
        RUNNING.set(true);
    }

    public static void stop() {
        RUNNING.set(false);
    }
}
