package br.dev.michaellopes.flutter_anycam.camera;

import android.util.Size;
import android.view.Surface;

import androidx.annotation.CallSuper;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CopyOnWriteArrayList;

import br.dev.michaellopes.flutter_anycam.model.ViewCameraSelector;
import br.dev.michaellopes.flutter_anycam.tensorflow.TfFrameHandler;
import br.dev.michaellopes.flutter_anycam.utils.CameraPermissionsUtil;
import br.dev.michaellopes.flutter_anycam.utils.FrameDeliveryGate;
import br.dev.michaellopes.flutter_anycam.utils.ImageAnalysisController;
import br.dev.michaellopes.flutter_anycam.utils.ImageMapperUtil;
import io.flutter.view.TextureRegistry;

public abstract class BaseCamera {
    private boolean isInitialed = false;
    protected final TextureRegistry.SurfaceTextureEntry texture;

    protected ViewCameraSelector cameraSelector;

    protected Size preferredSize = new Size(640, 480);

    protected Size resizeFrame = null;

    protected final Map<String, Object> params;

    protected final ImageMapperUtil imageAnalysisUtil = new ImageMapperUtil();

    /** Mutated on the main thread, iterated from analysis threads. */
    private final List<CameraBridge> bridges = new CopyOnWriteArrayList<>();

    private final FrameDeliveryGate frameDelivery = new FrameDeliveryGate();

    private ActionCall lastAction = null;
    protected int filter = 0;
    protected String type = "standard";
    protected boolean frameDeliveryEnabled = true;

    public BaseCamera(TextureRegistry.SurfaceTextureEntry texture, Map<String, Object> params) {
        this.texture = texture;
        if (params.get("cameraSelector") != null) {
            final Map<String, Object> cs = (Map<String, Object>) params.get("cameraSelector");
            cameraSelector = ViewCameraSelector.fromMap(cs);
        }
        if (params.get("preferredSize") != null) {
            final Map<String, Object> cs = (Map<String, Object>) params.get("preferredSize");
            preferredSize = new Size((int)cs.get("width"), (int)cs.get("height"));;
        }

        if (params.get("resizeFrame") != null) {
            final Map<String, Object> cs = (Map<String, Object>) params.get("resizeFrame");
            resizeFrame = new Size((int)cs.get("width"), (int)cs.get("height"));;
        }

        if (params.get("filter") != null) {
            final Integer fltr = (Integer) params.get("filter");
            if(fltr != null) {
                filter = fltr;
            }
        }

        if (params.get("type") != null) {
            final String tp = (String) params.get("type");
            if(tp != null) {
                type = tp;
            }
        }

        if (params.get("frameDeliveryEnabled") != null) {
            frameDeliveryEnabled = (Boolean) params.get("frameDeliveryEnabled");
        }

        this.params = params;
    }

    public boolean isStandard() {
        return  type.equals("standard");
    }

    public String getCameraId() {
        return cameraSelector.getId();
    }

    public boolean isRtsp() {
        return  cameraSelector.getCameraSelectorRTSP() != null;
    }

    public long getTextureId() {
        return texture.id();
    }

    public CameraBridge getBridgeByViewId(int viewId) {
        Object[] filter = bridges.stream().filter(item -> item.viewId == viewId).toArray();
        if(filter.length >= 1) {
            return (CameraBridge) filter[0];
        }
        return null;
    }

    public boolean containsBridgeByViewId(int viewId) {
      return  getBridgeByViewId(viewId) != null;
    }

    protected Surface getSurface() {
        return new Surface(texture.surfaceTexture());
    }

    public void onConnected(Map<String, Object> data) {
        data.put("textureId", getTextureId());
        for (CameraBridge bridge: bridges) {
            bridge.onConnected(data);
        }
        // Defensive copy: EventChannel no longer clears maps, but bridges must not mutate lastAction.
        lastAction = new BaseCamera.ActionCall("onConnected", new HashMap<>(data));
    }

    public void onDisconnected() {
        for (CameraBridge bridge: bridges) {
            bridge.onDisconnected();
        }

        lastAction = new BaseCamera.ActionCall( "onDisconnected");
    }

    public void onUnauthorized() {
        for (CameraBridge bridge: bridges) {
            bridge.onUnauthorized();
        }
        lastAction = new BaseCamera.ActionCall( "onUnauthorized");
    }

    public void onFailed(String message) {
        for (CameraBridge bridge: bridges) {
            bridge.onFailed(message);
        }
        lastAction = new BaseCamera.ActionCall( "onFailed", message);
    }

    /**
     * True when a new widget frame may be built now. Check before any conversion: the previous
     * frame still references reusable NV21 buffers (or a TF frame) until Flutter encodes it.
     */
    protected boolean canDeliverFrame() {
        return ImageAnalysisController.isRunning()
                && frameDeliveryEnabled
                && frameDelivery.isIdle()
                && !bridges.isEmpty();
    }

    /**
     * Fans the frame out to every bridge with at most one frame in flight per camera. A TF
     * frame that reaches no Dart listener is closed here, since Dart would never close it.
     * <p>
     * A TF frame has a single owner, so it goes only to the most recently attached view (the
     * top route when two screens share a camera); otherwise one view's close() would free the
     * frame the other is still running inference on.
     */
    public void  onVideoFrameReceived(Map<String, Object> imageData) {
        final Runnable onNoneDelivered = tfFrameCloser(imageData);
        final List<CameraBridge> targets = new ArrayList<>(bridges);
        if (onNoneDelivered != null && targets.size() > 1) {
            CameraBridge latest = targets.get(targets.size() - 1);
            targets.clear();
            targets.add(latest);
        }
        final FrameDeliveryGate.Delivery delivery = frameDelivery.tryBegin(targets.size(), onNoneDelivered);
        if (delivery == null) {
            if (!targets.isEmpty() && onNoneDelivered != null) onNoneDelivered.run();
            return;
        }
        for (CameraBridge bridge: targets) {
            bridge.onVideoFrameReceived(imageData, delivery::complete);
        }
    }

    private static Runnable tfFrameCloser(Map<String, Object> imageData) {
        Object id = imageData != null ? imageData.get("id") : null;
        if (!(id instanceof String) || imageData.containsKey("bytes") || imageData.containsKey("planes")) {
            return null;
        }
        final String frameId = (String) id;
        return () -> TfFrameHandler.getInstance().closeFrame(frameId);
    }

    public boolean existsBridge() {
       return !bridges.isEmpty();
    }

    public void removeBridge(CameraBridge bridge) {
        bridges.remove(bridge);
    }

    public void addBridge(CameraBridge bridge) {
        boolean runCall = !bridges.isEmpty();
        Object[] filter = bridges.stream().filter(item -> item.viewId == bridge.viewId).toArray();
        if(filter.length == 0) {
            bridges.add(bridge);
        }
        if(runCall && lastAction != null) {
            switch (lastAction.method) {
                case "onDisconnected":
                    bridge.onDisconnected();
                    break;
                case "onUnauthorized":
                    bridge.onUnauthorized();
                    break;
                case "onFailed":
                    bridge.onFailed((String)lastAction.data);
                    break;
                default:
                    bridge.onConnected(new HashMap<String, Object>() {{
                        putAll((Map<String, Object>)lastAction.data);
                    }});
                    break;
            }
        }
    }

    /** Always >= 1: {@code FrameRateLimiterUtil} rejects non-positive rates. */
    protected int getFps() {
        Object fps = params.get("fps");
        if (fps instanceof Number) {
            return Math.max(1, ((Number) fps).intValue());
        }
        return 5;
    }

    public synchronized void run() {
        if (cameraSelector.getCameraSelectorRTSP() != null) {
            init();
            isInitialed = true;
        } else if ("usb".equals(cameraSelector.getLensFacing())) {
            // USB access is UsbManager.requestPermission, not the CAMERA runtime permission.
            if (!isInitialed) {
                init();
                isInitialed = true;
            }
        } else if (!CameraPermissionsUtil.getInstance().hasCameraPermission()) {
            onUnauthorized();
            isInitialed = false;
        } else if (!isInitialed) {
            init();
            isInitialed = true;
        }
    }

    protected abstract void init();


    public void setZoom(float zoom) {}


    public void setExposureCompensation(int value) {}

    /** Stops event fan-out right away when the native teardown completes asynchronously. */
    protected void clearBridges() {
        bridges.clear();
    }

    @CallSuper
    public void dispose() {
        bridges.clear();
        try {
            texture.release();
        } catch (Exception e) {
            // The engine may already be detached when teardown completes asynchronously.
            android.util.Log.w("BaseCamera", "texture release failed: " + e.getMessage());
        }
    }

   static class ActionCall {
        final String method;
        final Object data;


       ActionCall(String method, Object data) {
           this.method = method;
           this.data = data;
       }

       ActionCall(String method) {
           this.method = method;
           this.data = null;
       }
   }
}
