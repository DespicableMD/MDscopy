import cv2
import numpy as np
from PIL import Image
import io

def process_image_and_mask(image_path: str):
    """
    Simple HSV-based segmentation -> binary mask (0/255)
    """
    img = cv2.imread(image_path)
    if img is None:
        raise RuntimeError("Cannot read image")
    # Resize large images for deterministic processing
    max_dim = 1200
    h, w = img.shape[:2]
    if max(h, w) > max_dim:
        scale = max_dim / max(h, w)
        img = cv2.resize(img, (int(w*scale), int(h*scale)), interpolation=cv2.INTER_AREA)

    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    h_chan, s_chan, v_chan = cv2.split(hsv)

    # Thresholds via Otsu
    _, s_mask = cv2.threshold(s_chan, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    _, v_mask = cv2.threshold(v_chan, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    combined = cv2.bitwise_and(s_mask, v_mask)

    kern = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7,7))
    cleaned = cv2.morphologyEx(combined, cv2.MORPH_CLOSE, kern, iterations=2)
    cleaned = cv2.morphologyEx(cleaned, cv2.MORPH_OPEN, kern, iterations=1)
    cleaned = fill_holes(cleaned)
    mask = keep_largest_component(cleaned)
    return mask, {}

def fill_holes(mask):
    im_floodfill = mask.copy()
    h, w = mask.shape[:2]
    mask2 = np.zeros((h+2, w+2), np.uint8)
    cv2.floodFill(im_floodfill, mask2, (0,0), 255)
    im_floodfill_inv = cv2.bitwise_not(im_floodfill)
    filled = mask | im_floodfill_inv
    return filled

def keep_largest_component(mask):
    contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    if not contours:
        return np.zeros_like(mask)
    largest = max(contours, key=cv2.contourArea)
    out = np.zeros_like(mask)
    cv2.drawContours(out, [largest], -1, 255, thickness=cv2.FILLED)
    return out

def mask_to_png_bytes(mask):
    im = Image.fromarray(mask.astype(np.uint8))
    buf = io.BytesIO()
    im.save(buf, format="PNG")
    return buf.getvalue()

def png_bytes_to_mask(b: bytes):
    im = Image.open(io.BytesIO(b)).convert("L")
    arr = np.array(im)
    _, bw = cv2.threshold(arr, 127, 255, cv2.THRESH_BINARY)
    return bw

def compute_area_mm2(mask, pixels_per_mm):
    area_pixels = int((mask > 0).sum())
    area_mm2 = area_pixels / (pixels_per_mm ** 2)
    return float(area_mm2)

def compute_mean_hsv_saturation(image_path, mask):
    img = cv2.imread(image_path)
    if img is None:
        return 0.0
    if mask.shape[:2] != img.shape[:2]:
        mask_resized = cv2.resize(mask, (img.shape[1], img.shape[0]), interpolation=cv2.INTER_NEAREST)
    else:
        mask_resized = mask
    hsv = cv2.cvtColor(img, cv2.COLOR_BGR2HSV)
    s = hsv[:,:,1]
    masked_s = s[mask_resized>0]
    if masked_s.size == 0:
        return 0.0
    return float(masked_s.mean())
