Markdown
# Digital Makeup & Filter System (MATLAB)

![MATLAB](https://img.shields.io/badge/Made%20with-MATLAB-orange) ![Status](https://img.shields.io/badge/Status-Completed-brightgreen)

## 📌 Project Description
This project implements a digital makeup and face filter application using **fundamental image processing algorithms** rather than pre-built AI or Computer Vision toolboxes.

The goal is to demonstrate a deep understanding of:
* **Color Space Transformations (YCbCr)** for skin detection.
* **Morphological Operations** for mask cleaning.
* **Geometric Feature Extraction** for locating facial features.
* **Matrix Manipulations** for applying filters and blending layers.

## 🚀 Key Features
* **Skin Detection Algorithm:** Uses YCbCr thresholds (`Cb: 77-127`, `Cr: 133-173`) to isolate skin regions robustly.
* **Smart Feature Localization:** Calculates cheek and eye areas dynamically based on the face bounding box ratios.
* **Digital Makeup:** Applies blush and eyeshadow effects using Gaussian-smoothed masks for a natural look.
* **Post-Processing:** Includes a Vignette filter and butterfly asset overlay.
* **No Black-Box AI:** All algorithms are implemented from scratch using matrix logic.

## 📂 Repository Structure