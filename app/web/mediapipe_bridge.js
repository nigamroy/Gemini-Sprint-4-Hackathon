/**
 * PhysioMirror — Local RAM-Only MediaPipe 3D Pose Landmarker Bridge.
 *
 * MODEL PRECISION:
 * - Loads `pose_landmarker_full` (float16) for higher 3D world-landmark depth
 *   accuracy on knees, hips, and shoulders, with clean fallback to `lite`.
 * - Enforces 0.60 detection/presence/tracking confidence to eliminate ghost noise.
 *
 * PRIVACY GUARANTEE (Rule 02 — Zero-Video Policy):
 * - Camera frames stay strictly inside volatile browser RAM for real-time
 *   WebGL/WASM PoseLandmarker inference and are discarded immediately (<16 ms).
 * - ZERO MediaRecorder usage.
 * - ZERO canvas.toDataURL / toBlob image exports.
 * - ZERO localStorage / IndexedDB frame persistence.
 * - ZERO network uploads of camera pixels or video.
 */

const MEDIAPIPE_VISION_ESM =
  'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14/vision_bundle.mjs';
const MEDIAPIPE_WASM_ROOT =
  'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.14/wasm';
const POSE_MODEL_FULL_URL =
  'https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_full/float16/1/pose_landmarker_full.task';
const POSE_MODEL_LITE_URL =
  'https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_lite/float16/1/pose_landmarker_lite.task';

let poseLandmarker = null;
let visionInitPromise = null;
let activeStream = null;
let activeVideo = null;
let rafId = null;
let isRunning = false;
let lastVideoTime = -1;

async function ensurePoseLandmarker() {
  if (poseLandmarker) return poseLandmarker;
  if (visionInitPromise) return visionInitPromise;

  visionInitPromise = (async () => {
    const visionModule = await import(MEDIAPIPE_VISION_ESM);
    const { FilesetResolver, PoseLandmarker } = visionModule;
    const fileset = await FilesetResolver.forVisionTasks(MEDIAPIPE_WASM_ROOT);

    const commonOptions = {
      runningMode: 'VIDEO',
      numPoses: 1,
      minPoseDetectionConfidence: 0.6,
      minPosePresenceConfidence: 0.6,
      minTrackingConfidence: 0.6,
      outputSegmentationMasks: false,
    };

    const attempts = [
      { modelAssetPath: POSE_MODEL_FULL_URL, delegate: 'GPU' },
      { modelAssetPath: POSE_MODEL_FULL_URL, delegate: 'CPU' },
      { modelAssetPath: POSE_MODEL_LITE_URL, delegate: 'GPU' },
      { modelAssetPath: POSE_MODEL_LITE_URL, delegate: 'CPU' },
    ];

    let lastErr = null;
    for (const baseOptions of attempts) {
      try {
        poseLandmarker = await PoseLandmarker.createFromOptions(fileset, {
          baseOptions,
          ...commonOptions,
        });
        return poseLandmarker;
      } catch (err) {
        lastErr = err;
      }
    }
    throw lastErr || new Error('Failed to initialize MediaPipe PoseLandmarker.');
  })();

  try {
    return await visionInitPromise;
  } catch (err) {
    visionInitPromise = null;
    throw err;
  }
}

async function waitForContainer(containerId, timeoutMs = 1200) {
  const start = performance.now();
  while (performance.now() - start < timeoutMs) {
    const el = document.getElementById(containerId);
    if (el) return el;
    await new Promise((resolve) => setTimeout(resolve, 40));
  }
  return null;
}

function stopCamera() {
  isRunning = false;
  lastVideoTime = -1;

  if (rafId !== null) {
    cancelAnimationFrame(rafId);
    rafId = null;
  }

  if (activeStream) {
    for (const track of activeStream.getTracks()) {
      try {
        track.stop();
      } catch (_) {}
    }
    activeStream = null;
  }

  if (activeVideo) {
    try {
      activeVideo.pause();
      activeVideo.srcObject = null;
      if (activeVideo.parentNode) {
        activeVideo.parentNode.removeChild(activeVideo);
      }
    } catch (_) {}
    activeVideo = null;
  }
}

function isSupported() {
  return Boolean(
    typeof window !== 'undefined' &&
      typeof navigator !== 'undefined' &&
      navigator.mediaDevices &&
      typeof navigator.mediaDevices.getUserMedia === 'function'
  );
}

async function startCamera(containerId, onLandmarks, onError) {
  const reportError = (msg) => {
    if (typeof onError === 'function') {
      try {
        onError(String(msg));
      } catch (_) {}
    }
  };

  if (!isSupported()) {
    reportError('Webcam API is not supported in this browser.');
    return false;
  }

  stopCamera();

  try {
    const stream = await navigator.mediaDevices.getUserMedia({
      video: {
        facingMode: 'user',
        width: { min: 640, ideal: 1280 },
        height: { min: 480, ideal: 720 },
        frameRate: { ideal: 30, max: 60 },
      },
      audio: false,
    });
    activeStream = stream;

    const video = document.createElement('video');
    video.autoplay = true;
    video.playsInline = true;
    video.muted = true;
    video.srcObject = stream;
    video.style.width = '100%';
    video.style.height = '100%';
    video.style.objectFit = 'cover';
    video.style.transform = 'scaleX(-1)';
    video.style.display = 'block';
    video.style.backgroundColor = '#181817';
    activeVideo = video;

    const container = await waitForContainer(containerId);
    if (container) {
      container.innerHTML = '';
      container.appendChild(video);
    }

    await video.play();

    const landmarker = await ensurePoseLandmarker();
    isRunning = true;
    lastVideoTime = -1;

    const processNextFrame = () => {
      if (!isRunning || !activeVideo) return;

      if (
        activeVideo.readyState >= 2 &&
        activeVideo.videoWidth > 0 &&
        activeVideo.currentTime !== lastVideoTime
      ) {
        lastVideoTime = activeVideo.currentTime;
        const ts = performance.now();

        try {
          const result = landmarker.detectForVideo(activeVideo, ts);
          const normPose =
            result && result.landmarks && result.landmarks.length > 0
              ? result.landmarks[0]
              : [];
          const worldPose =
            result && result.worldLandmarks && result.worldLandmarks.length > 0
              ? result.worldLandmarks[0]
              : [];

          if (typeof onLandmarks === 'function') {
            onLandmarks({
              landmarks: normPose.map((lm) => ({
                x: lm.x,
                y: lm.y,
                z: lm.z,
                visibility: typeof lm.visibility === 'number' ? lm.visibility : 0.9,
              })),
              worldLandmarks: worldPose.map((lm) => ({
                x: lm.x,
                y: lm.y,
                z: lm.z,
                visibility: typeof lm.visibility === 'number' ? lm.visibility : 0.9,
              })),
              ts,
            });
          }
        } catch (frameErr) {
          console.warn('[PhysioMirrorPose] Frame inference skipped:', frameErr);
        }
      }

      rafId = requestAnimationFrame(processNextFrame);
    };

    rafId = requestAnimationFrame(processNextFrame);
    return true;
  } catch (err) {
    stopCamera();
    const name = err && err.name ? err.name : 'CameraError';
    if (name === 'NotAllowedError' || name === 'PermissionDeniedError') {
      reportError(
        'Camera permission was denied. You can allow webcam access or continue in Interactive 3D Demo Mode.'
      );
    } else if (name === 'NotFoundError' || name === 'DevicesNotFoundError') {
      reportError(
        'No webcam was detected on this device. Switched to Interactive 3D Demo Mode.'
      );
    } else {
      reportError(
        `Could not start local MediaPipe pose tracker (${err?.message || name}). Switched to Interactive 3D Demo Mode.`
      );
    }
    return false;
  }
}

window.PhysioMirrorPose = {
  startCamera,
  stopCamera,
  isSupported,
};
