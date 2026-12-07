clear; clc; close all;

% Load the 30m open-air shot alongside our two behind-wall tests (sealed vs. unsealed)
[x30, Fs]         = audioread('30_m_open.wav');
[y30_sealed, Fs1] = audioread('30_m_wall.wav');
[y30_diff, Fs2]   = audioread('30_m_wall_2.wav'); 

% Crop out map echoes and get the frequency spectrum for all three recordings
NFFT = 8192;
[f,  mag_open]   = cleanAndComputeSpectrum(x30,        Fs,  NFFT);
[f1, mag_sealed] = cleanAndComputeSpectrum(y30_sealed, Fs1, NFFT);
[f2, mag_diff]   = cleanAndComputeSpectrum(y30_diff,   Fs2, NFFT);

% Line up the frequency axes in case the OBS recording had a different sample rate
if Fs1 ~= Fs, mag_sealed = interp1(f1, mag_sealed, f, 'linear', 'extrap'); end
if Fs2 ~= Fs, mag_diff   = interp1(f2, mag_diff,   f, 'linear', 'extrap'); end

% Smooth out the comb-filtering ripples so the overall drop is easy to compare
smoothFactor = 35;
s_open   = smoothdata(mag_open,   'gaussian', smoothFactor);
s_sealed = smoothdata(mag_sealed, 'gaussian', smoothFactor);
s_diff   = smoothdata(mag_diff,   'gaussian', smoothFactor);

% Plot the side-by-side comparison for Slide 8
fig = figure('Name', 'Slide 8: Sealed Wall vs. Edge Diffraction', 'Position', [100, 100, 1100, 430]);
theme(fig, "dark");

% Left plot: sealed concrete wall where sound has to pass straight through
subplot(1, 2, 1);
semilogx(f, s_open,   'b', 'LineWidth', 2); hold on;
semilogx(f, s_sealed, 'r', 'LineWidth', 2);
xline(716, '--y', '716 Hz Cutoff', 'LabelVerticalAlignment', 'bottom', 'LineWidth', 1.2);
title('1. Sealed Concrete Wall (Pure Low-Pass Occlusion)');
xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
xlim([20 20000]); ylim([-120 -45]); grid on;
legend('30m Open Air', 'Sealed Wall (~15 dB Treble Drop)', 'Location', 'southwest');

% Right plot: unsealed wall where high frequencies bend around nearby openings
subplot(1, 2, 2);
semilogx(f, s_open, 'b', 'LineWidth', 2); hold on;
semilogx(f, s_diff, 'm', 'LineWidth', 2);
xline(716, '--y', '716 Hz Cutoff', 'LabelVerticalAlignment', 'bottom', 'LineWidth', 1.2);
title('2. Unsealed Corridor / Skybox (Edge Diffraction Leakage)');
xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
xlim([20 20000]); ylim([-120 -45]); grid on;
legend('30m Open Air', 'Diffracted Path (~4 dB Uniform Drop)', 'Location', 'southwest');

% Converts stereo to mono, crops the 160ms direct blast, windows it, and runs the FFT
function [f, mag_dB] = cleanAndComputeSpectrum(signal, Fs, NFFT)
    if size(signal, 2) > 1
        signal = mean(signal, 2);
    end
    [~, peak_idx] = max(abs(signal));
    start_idx = max(1, peak_idx - round(0.01 * Fs));
    end_idx   = min(length(signal), peak_idx + round(0.15 * Fs));
    direct_blast = signal(start_idx:end_idx);

    N_win = length(direct_blast);
    win = 0.5 * (1 - cos(2 * pi * (0:N_win-1)' / (N_win - 1)));
    windowed_sig = direct_blast .* win;

    Y = fft(windowed_sig, NFFT);
    P1 = abs(Y(1:NFFT/2 + 1) / N_win);
    P1(2:end-1) = 2 * P1(2:end-1);
    f = Fs * (0:(NFFT/2)) / NFFT;
    mag_dB = 20 * log10(P1 + eps);
end
