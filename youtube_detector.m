clear; clc; close all;

% Load the test gunshot audio file
yt_file = 'random_shot.wav';
[yt_sig, Fs] = audioread(yt_file);

% Convert to mono if the recording has 2 channels
if size(yt_sig, 2) > 1
    yt_sig = mean(yt_sig, 2);
end

% Crop around the loudest peak (10 ms before to 150 ms after) to cut out background noise and echoes
[~, peak_idx] = max(abs(yt_sig));
start_idx = max(1, peak_idx - round(0.01 * Fs));
end_idx   = min(length(yt_sig), peak_idx + round(0.15 * Fs));
blast_yt  = yt_sig(start_idx:end_idx);

% Send the cropped shot through our 1st-order shelving Simulink wall model
t_vec   = (0:length(blast_yt)-1)' / Fs;
sim_in  = [t_vec, blast_yt];

out_sim = sim('CS2_Wall_1stOrder.slx');
sim_out = out_sim.sim_out;

% Window both clips and run the FFT
NFFT = 8192;
[f, mag_yt]  = windowAndFFT(blast_yt, Fs, NFFT);
[~, mag_sim] = windowAndFFT(sim_out,  Fs, NFFT);

% Grab the average bass (100-600 Hz) and treble (2-8 kHz) levels
low_yt  = mean(mag_yt(f >= 100 & f <= 600));    % Low end passes through walls, so it tracks distance
high_yt = mean(mag_yt(f >= 2000 & f <= 8000));  % High end gets blocked by walls
drop_yt = low_yt - high_yt;

% Check if the treble drop is steep enough to mean there's a concrete wall in the way
if drop_yt > 19.5
    wall_status = 'BEHIND WALL (Occluded)';
else
    wall_status = 'OPEN AIR (Direct Line of Sight)';
end

% Estimate distance using our 10m (-58.6 dB) and 30m (-65.1 dB) bass calibration
est_meters = 10 * 10^((-58.6 - low_yt) / 13.62);

fprintf('\n====================================================\n');
fprintf('  Random Shot Distance Analysis: %s\n', yt_file);
fprintf('====================================================\n');
fprintf('  Spectral Drop (Bass - Treble): %.1f dB\n', drop_yt);
fprintf('  Occlusion Status:              %s\n', wall_status);
fprintf('  Low-Band Bass Energy:          %.1f dB\n', low_yt);
fprintf('  Estimated Distance:            ~%.1f meters\n', est_meters);
fprintf('====================================================\n\n');

% Plot the original gunshot against what it would sound like behind a Simulink wall
fig = figure('Name', 'Random Gunshot Classification & Simulink Comparison');
theme(fig, "dark");

smoothFactor = 45;
semilogx(f, smoothdata(mag_yt,  'gaussian', smoothFactor), 'b', 'LineWidth', 2); hold on;
semilogx(f, smoothdata(mag_sim, 'gaussian', smoothFactor), 'g', 'LineWidth', 2);

xline(716, '--y', 'Measured Cutoff (716 Hz)', 'LabelVerticalAlignment', 'bottom', 'LineWidth', 1.2);
xline(800, '--c', 'Steam Audio API (800 Hz)', 'LabelVerticalAlignment', 'top',    'LineWidth', 1.2);

title(['Random Shot Analysis: ', yt_file], 'Interpreter', 'none');
xlabel('Frequency (Hz)');
ylabel('Magnitude (dB)');
xlim([20 20000]); grid on;
legend('Random Shot', 'Simulated Through Simulink Wall', 'Location', 'southwest');

% Applies a Hanning window and computes the single-sided FFT in dB
function [f, mag_dB] = windowAndFFT(sig, Fs, NFFT)
    N_win = length(sig);
    win = 0.5 * (1 - cos(2 * pi * (0:N_win-1)' / (N_win - 1)));
    Y = fft(sig .* win, NFFT);
    P1 = abs(Y(1:NFFT/2 + 1) / N_win);
    P1(2:end-1) = 2 * P1(2:end-1);
    f = Fs * (0:(NFFT/2)) / NFFT;
    mag_dB = 20 * log10(P1 + eps);
end
