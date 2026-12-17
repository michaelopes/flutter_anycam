package br.dev.michaellopes.flutter_anycam.utils;

import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertTrue;

import org.junit.After;
import org.junit.Test;

public class ImageAnalysisControllerTest {

    @After
    public void reset() {
        ImageAnalysisController.start();
    }

    @Test
    public void stopPausesAndStartResumes() {
        assertTrue(ImageAnalysisController.isRunning());
        ImageAnalysisController.stop();
        assertFalse(ImageAnalysisController.isRunning());
        ImageAnalysisController.start();
        assertTrue(ImageAnalysisController.isRunning());
    }
}
