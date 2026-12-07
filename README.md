# Continuous-Time LTI Filter Modeling and Spectral Identification of Real-Time Sound Occlusion in Counter-Strike 2

**Course:** ELEX 7610 – Linear Physical Systems  
**Author:** Mateo Dejo-Balbuena (A01411291, Set 5S)  
**Date:** December 6, 2026  

## Project Overview
This project reverse-engineers the real-time acoustic occlusion and distance attenuation physics of Valve's **Steam Audio SDK** inside *Counter-Strike 2 (CS2)*. Using controlled mono AWP gunshot recordings at 10 m and 30 m (both in open air and behind solid concrete walls), we extract empirical frequency responses via Hanning-windowed, zero-padded FFT analysis (`NFFT = 8192`), derive a continuous-time LTI transfer function $H(s)$, verify it in **Simulink**, and build an automated MATLAB classifier capable of predicting **wall occlusion** and **shooter distance** from raw audio.

## Repository Contents

### MATLAB Scripts
* `soundconvert.m` – Isolates the 160 ms direct gunshot wavefront, applies a Hanning window + zero-padding (`NFFT = 8192`), plots open-air vs. wall spectra (10 m & 30 m), visualizes the FFT preprocessing pipeline, and computes empirical LTI parameters ($K$, $f_c$, $\omega_c$).
* `simulink_verification.m` – Feeds 30 m open-air audio through both Simulink models and overlays the simulated outputs against the real *CS2* behind-the-wall recording.
* `youtube_detector.m` – Automated dual-feature acoustic classifier that detects **Open Air vs. Behind Wall** (`Bass - Treble > 19.5 dB`) and estimates **shooter distance** from low-band bass energy (`100–600 Hz`).
* `slide8diffcomparison.m` – Compares pure concrete low-pass occlusion (`30_m_wall.wav`) against edge diffraction around unsealed corridors/skyboxes (`30_m_wall_2.wav`).

### Simulink Models
* `CS2_Wall_2ndOrder.slx` – Iteration 1 Simulink model (2nd-order low-pass filter, `-40 dB/decade` roll-off).
* `CS2_Wall_1stOrder.slx` – Iteration 2 Simulink model (1st-order low-pass filter with a `0.21` parallel high-frequency shelf, matching Steam Audio's 3-band EQ architecture).

### Audio Datasets & Documentation
* `10_m_open.wav`, `10_m_wall.wav`, `30_m_open.wav`, `30_m_wall.wav` – Controlled *de_dust2* baseline mono AWP recordings.
* `30_m_wall_2.wav` – Secondary 30 m behind-wall recording demonstrating acoustic edge diffraction near unsealed geometry.
* `random_shot.wav` – Blind validation recording captured alongside `cl_showpos 1` coordinates (`21.7 m` true distance).
* `Final_Report.pdf` & `Presentation_Slides.pdf` – Complete ELEX 7610 written report and presentation deck.

## Derived Continuous-Time LTI Model
From the 30 m concrete wall transfer function $H(j\omega) = Y_{30}(j\omega)/X_{30}(j\omega)$:
* **Passband Gain ($100\text{–}500\text{ Hz}$):** $K = 0.804$ (`-1.89 dB`)
* **$-3\text{ dB}$ Cutoff Frequency:** $f_c = 716.0\text{ Hz}$ ($\omega_c = 4498.6\text{ rad/s}$, aligning closely with Valve's documented `800 Hz` Steam Audio crossover)
* **High-Frequency Transmission Shelf:** $K_{\text{high}} = 0.21$ (`~ -13.6 dB`)

$$H(s) = \frac{Y(s)}{X(s)} = \frac{2672.2}{s + 4498.6} + 0.21 = \frac{0.21s + 3616.9}{s + 4498.6}$$

$$\frac{dy(t)}{dt} + 4498.6\,y(t) = 0.21\frac{dx(t)}{dt} + 3616.9\,x(t)$$

## Key Results
* **100% Classification Accuracy** across all baseline recordings (`10m Open`, `10m Wall`, `30m Open`, `30m Wall`).
* **Blind Coordinate-Verified Validation (`random_shot.wav`):** Classified an unseen shot as **`OPEN AIR`** (`16.5 dB` spectral drop) at **`22.4 m`** (`-63.4 dB` bass energy), achieving **3.2% error** against the true `cl_showpos` 3D Euclidean distance of **`21.7 m`** (`1,140.4 Hammer units`).
