#!/bin/bash
set -e

echo "1. Creating requirements.txt..."
cat << 'EOF' > requirements.txt
opencv-python-headless
numpy
pypdfium2
ezdxf
EOF

echo "2. Creating main.py..."
cat << 'EOF' > main.py
import sys
import os
import cv2
import numpy as np
import pypdfium2 as pdfium
import ezdxf


def load_sheet_as_image(file_path, dpi=300):
    """PNG/JPG ya PDF (page 1) ko OpenCV image mein load karta hai."""
    ext = os.path.splitext(file_path)[1].lower()
    if ext == ".pdf":
        pdf = pdfium.PdfDocument(file_path)
        page = pdf[0]
        scale = dpi / 72.0
        bitmap = page.render(scale=scale)
        pil_image = bitmap.to_pil()
        img = cv2.cvtColor(np.array(pil_image), cv2.COLOR_RGB2BGR)
        return img
    elif ext in [".png", ".jpg", ".jpeg", ".tif", ".tiff"]:
        img = cv2.imread(file_path)
        if img is None:
            raise ValueError(f"Image load nahi hui: {file_path}")
        return img
    else:
        raise ValueError("Sirf PNG, JPG, TIF, ya PDF file supported hai.")


def process_and_export_dxf(input_path, output_dxf="C-CADA-MAP-VILLAGE.dxf"):
    print(f"Processing: {input_path}")
    img = load_sheet_as_image(input_path)
    height, width = img.shape[:2]

    # 1. Grayscale aur noise cleanup
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    thresh = cv2.adaptiveThreshold(
        gray, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
        cv2.THRESH_BINARY_INV, 15, 10
    )

    # 2. Plot aur boundary contours nikalna
    contours, hierarchy = cv2.findContours(
        thresh, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_SIMPLE
    )

    # 3. DXF aur Standard Layers banana
    doc = ezdxf.new("R2010")
    msp = doc.modelspace()

    doc.layers.add("C-SITE-BASE-VILLAGE", color=1)    # Red: Outer Village Boundary
    doc.layers.add("C-PARC-VECT-VILLAGE", color=3)    # Green: Plot Boundaries
    doc.layers.add("C-CADA-DETAIL-VILLAGE", color=8)  # Grey: Small Details / Noise

    if not contours:
        print("Koi contours nahi mile.")
        return

    areas = [cv2.contourArea(c) for c in contours]
    max_area = max(areas) if areas else 0

    plot_count = 0
    for cnt, area in zip(contours, areas):
        if area < 50:
            continue

        epsilon = 0.002 * cv2.arcLength(cnt, True)
        approx = cv2.approxPolyDP(cnt, epsilon, True)

        points = [(float(pt[0][0]), float(height - pt[0][1])) for pt in approx]
        if len(points) < 2:
            continue

        if area >= max_area * 0.85:
            layer = "C-SITE-BASE-VILLAGE"
        elif area >= 500:
            layer = "C-PARC-VECT-VILLAGE"
            plot_count += 1
        else:
            layer = "C-CADA-DETAIL-VILLAGE"

        msp.add_lwpolyline(points, close=True, dxfattribs={"layer": layer})

    doc.saveas(output_dxf)
    print(f"Done! '{output_dxf}' ban gaya hai. Total plots detected: {plot_count}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Use: python3 main.py <village_sheet.pdf_ya_png>")
    else:
        process_and_export_dxf(sys.argv[1])
EOF

echo "3. Installing Python packages..."
pip install -r requirements.txt

echo "4. Pushing to GitHub..."
git add requirements.txt main.py
git commit -m "Add PNG/PDF to layered DXF starter script" || echo "Nothing new to commit."
git push

echo "Setup complete!"
