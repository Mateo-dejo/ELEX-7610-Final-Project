clear; clc; close all;

% Load the 4 baseline AWP recordings from Dust 2
[x10, Fs] = audioread('10_m_open.wav');
[y10, ~]  = audioread('10_m_wall.wav');
[x30, ~]  = audioread('30_m_open.wav');
[y30, ~]  = audioread('30_m_wall.wav');

% Crop out map echoes and get the frequency spectrum for each shot
NFFT = 8192;
[f, mag_x10] = cleanAndComputeSpectrum(x10, Fs, NFFT);
[~, mag_y10] = cleanAndComputeSpectrum(y10, Fs, NFFT);
[~, mag_x30] = cleanAndComputeSpectrum(x30, Fs, NFFT);
[~, mag_y30] = cleanAndComputeSpectrum(y30, Fs, NFFT);

% Smooth out the jagged comb-filtering ripples so the overall trend is readable
smoothFactor = 25;
s_x10 = smoothdata(mag_x10, 'gaussian', smoothFactor);
s_y10 = smoothdata(mag_y10, 'gaussian', smoothFactor);
s_x30 = smoothdata(mag_x30, 'gaussian', smoothFactor);
s_y30 = smoothdata(mag_y30, 'gaussian', smoothFactor);

% Plot the 3-panel comparison (10m wall, 30m wall, and 10m vs 30m distance)
fig = figure('Name', 'CS2 Acoustic Occlusion Analysis');
theme(fig, "dark");

% 10 Meters: Open Air vs. Concrete Wall
subplot(3, 1, 1);
semilogx(f, s_x10, 'b', 'LineWidth', 2); hold on;
semilogx(f, s_y10, 'r', 'LineWidth', 2);
xline(800,  '--c', '800 Hz',  'LabelVerticalAlignment', 'bottom', 'LineWidth', 1.2);
xline(1000, '--y', '1000 Hz', 'LabelVerticalAlignment', 'top',    'LineWidth', 1.2);
title('10 Meters: Open Air vs. Concrete Wall Occlusion');
xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
xlim([20 20000]); grid on;
legend('Open Air Input x_{10}(t)', 'Behind Wall Output y_{10}(t)', 'Location', 'southwest');

% 30 Meters: Open Air vs. Concrete Wall
subplot(3, 1, 2);
semilogx(f, s_x30, 'b', 'LineWidth', 2); hold on;
semilogx(f, s_y30, 'r', 'LineWidth', 2);
xline(800,  '--c', '800 Hz',  'LabelVerticalAlignment', 'bottom', 'LineWidth', 1.2);
xline(1000, '--y', '1000 Hz', 'LabelVerticalAlignment', 'top',    'LineWidth', 1.2);
title('30 Meters: Open Air vs. Concrete Wall Occlusion');
xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
xlim([20 20000]); grid on;
legend('Open Air Input x_{30}(t)', 'Behind Wall Output y_{30}(t)', 'Location', 'southwest');

% Distance Effect: 10m Open Air vs. 30m Open Air
subplot(3, 1, 3);
semilogx(f, s_x10, 'b', 'LineWidth', 2); hold on;
semilogx(f, s_x30, 'g', 'LineWidth', 2);
xline(800,  '--c', '800 Hz',  'LabelVerticalAlignment', 'bottom', 'LineWidth', 1.2);
xline(1000, '--y', '1000 Hz', 'LabelVerticalAlignment', 'top',    'LineWidth', 1.2);
title('Distance Effect: 10m Open Air vs. 30m Open Air');
xlabel('Frequency (Hz)'); ylabel('Magnitude (dB)');
xlim([20 20000]); grid on;
legend('10m Open Air x_{10}(t)', '30m Open Air x_{30}(t)', 'Location', 'southwest');

% Quick visual check of how windowing and zero-padding look on 30_m_wall.wav
[sig, Fs] = audioread('30_m_wall.wav');

% Grab just the 160 ms direct blast around the loudest peak
[~, peak_idx] = max(abs(sig));
direct_blast = sig(max(1, peak_idx - round(0.01*Fs)) : min(length(sig), peak_idx + round(0.15*Fs)));

% Taper both edges to zero with a Hanning window
N_win = length(direct_blast);
win = 0.5 * (1 - cos(2 * pi * (0:N_win-1)' / (N_win - 1)));
windowed_sig = direct_blast .* win;

% Pad with zeros to 8192 samples and repeat twice to show what the FFT sees
padded_sig = [windowed_sig; zeros(8192 - N_win, 1)];
repeated_fft_view = [padded_sig; padded_sig];

% Plot the 3 preprocessing stages
fig_demo = figure('Name', 'FFT Preprocessing Pipeline');
theme(fig_demo, "dark");

subplot(3, 1, 1);
plot(direct_blast, 'r', 'LineWidth', 1.2); hold on;
plot(win * max(abs(direct_blast)), '--y', 'LineWidth', 1.5);
title('1. Isolated 160ms Gunshot + Hanning Window Envelope');
ylabel('Amplitude'); legend('Raw Direct Blast', 'Hanning Window'); grid on;

subplot(3, 1, 2);
plot(windowed_sig, 'c', 'LineWidth', 1.2);
title('2. Windowed Signal (Start & End Smoothly Tapered to Zero)');
ylabel('Amplitude'); grid on;

subplot(3, 1, 3);
plot(repeated_fft_view, 'g', 'LineWidth', 1.2);
xline(8192, '--w', 'FFT Repeat (0-to-0)', 'LabelVerticalAlignment', 'top', 'LineWidth', 1.2);
title('3. Zero-Padded to 8192 Samples (How FFT Sees Infinite Repetition)');
xlabel('Sample Index (n)'); ylabel('Amplitude'); grid on;

% Find the wall's transfer function by subtracting open air from behind-wall (in dB)
f_col  = f(:);
H_wall = s_y30(:) - s_x30(:);

% Average the low-end drop (100-500 Hz) to get the passband gain K
pass_dB = mean(H_wall(f_col >= 100 & f_col <= 500));
K = 10^(pass_dB / 20);

% Find the -3 dB cutoff frequency where the curve drops 3 dB below the passband
cutoff_target = pass_dB - 3.0;
valid_idx = find(f_col > 500 & H_wall <= cutoff_target, 1, 'first');

if ~isempty(valid_idx)
    fc = f_col(valid_idx);
else
    fc = 1000; % Backup value just in case the curve rolls off too slowly
end
wc = 2 * pi * fc;

fprintf('Passband Drop: %.2f dB -> Gain K = %.3f\n', pass_dB, K);
fprintf('Cutoff Freq fc = %.1f Hz -> wc = %.1f rad/s\n', fc, wc);

% Helper function: crops to the direct blast, windows it, and runs a single-sided FFT
function [f, mag_dB] = cleanAndComputeSpectrum(signal, Fs, NFFT)

    % Keep 10 ms before the peak and 150 ms after to cut out canyon reverb
    [~, peak_idx] = max(abs(signal));
    start_idx = max(1, peak_idx - round(0.01 * Fs));
    end_idx   = min(length(signal), peak_idx + round(0.15 * Fs));
    direct_blast = signal(start_idx:end_idx);
    
    % Multiply by a Hanning window so the edges hit zero cleanly (prevents spectral leakage)
    N_win = length(direct_blast);
    win = 0.5 * (1 - cos(2 * pi * (0:N_win-1)' / (N_win - 1)));
    windowed_sig = direct_blast .* win;
    
    % Run the FFT and convert to single-sided magnitude in dB
    L = length(windowed_sig);
    Y = fft(windowed_sig, NFFT);
    P2 = abs(Y / L);
    P1 = P2(1:NFFT/2 + 1);
    P1(2:end-1) = 2 * P1(2:end-1);
    f = Fs * (0:(NFFT/2)) / NFFT;
    mag_dB = 20 * log10(P1 + eps);
end
