clear; clc; close all;

% Load the 30m open-air and behind-the-wall recordings
[x30, Fs] = audioread('30_m_open.wav');
[y30, ~]  = audioread('30_m_wall.wav');

% Crop both files down to the 160ms direct blast to get rid of late map echoes
blast_x30 = isolateDirectBlast(x30, Fs);
blast_y30 = isolateDirectBlast(y30, Fs);

% Build the [time, amplitude] input matrix that Simulink's From Workspace block expects
t_vec  = (0:length(blast_x30)-1)' / Fs;
sim_in = [t_vec, blast_x30];

% Run the open-air shot through both Simulink wall models and grab the outputs
out_1st     = sim('CS2_Wall_1stOrder.slx');
sim_out_1st = out_1st.sim_out;

out_2nd     = sim('CS2_Wall_2ndOrder.slx');
sim_out_2nd = out_2nd.sim_out;

% Window all 4 signals and take their FFTs so we can compare them in frequency
NFFT = 8192;
[f, mag_x30]     = windowAndFFT(blast_x30,   Fs, NFFT);
[~, mag_y30]     = windowAndFFT(blast_y30,   Fs, NFFT);
[~, mag_sim_1st] = windowAndFFT(sim_out_1st, Fs, NFFT);
[~, mag_sim_2nd] = windowAndFFT(sim_out_2nd, Fs, NFFT);

% Smooth out the noisy comb-filtering ripples so the curves are easy to compare
smoothFactor = 25;
s_x30     = smoothdata(mag_x30,     'gaussian', smoothFactor);
s_y30     = smoothdata(mag_y30,     'gaussian', smoothFactor);
s_sim_1st = smoothdata(mag_sim_1st, 'gaussian', smoothFactor);
s_sim_2nd = smoothdata(mag_sim_2nd, 'gaussian', smoothFactor);

% Plot the real game audio vs. our 1st-order and 2nd-order Simulink models
fig = figure('Name', 'Simulink LTI Filter Verification (30m)');
theme(fig, "dark");

semilogx(f, s_x30,     'b', 'LineWidth', 2);   hold on;
semilogx(f, s_y30,     'r', 'LineWidth', 2);
semilogx(f, s_sim_1st, 'g', 'LineWidth', 2.2);
semilogx(f, s_sim_2nd, 'm', 'LineWidth', 2.0);

xline(716, '--y', 'Measured Cutoff (716 Hz)', 'LabelVerticalAlignment', 'bottom', 'LineWidth', 1.2);
xline(800, '--c', 'Steam Audio API (800 Hz)', 'LabelVerticalAlignment', 'top',    'LineWidth', 1.2);

title('30m Acoustic Occlusion: Real Game Audio vs. Simulink LTI Filter');
xlabel('Frequency (Hz)');
ylabel('Magnitude (dB)');
xlim([20 20000]);
grid on;
legend('30m Open Air Input x_{30}(t)', ...
       '30m Real Wall Recording y_{30}(t)', ...
       '1st-Order Simulink Filter (-20 dB/dec)', ...
       '2nd-Order Simulink Filter (-40 dB/dec)', ...
       'Location', 'southwest');

% Keeps 10 ms before the gunshot peak and 150 ms after
function direct_blast = isolateDirectBlast(signal, Fs)
    [~, peak_idx] = max(abs(signal));
    start_idx = max(1, peak_idx - round(0.01 * Fs));
    end_idx   = min(length(signal), peak_idx + round(0.15 * Fs));
    direct_blast = signal(start_idx:end_idx);
end

% Tapers the edges with a Hanning window and computes the single-sided FFT in dB
function [f, mag_dB] = windowAndFFT(sig, Fs, NFFT)
    N_win = length(sig);
    win = 0.5 * (1 - cos(2 * pi * (0:N_win-1)' / (N_win - 1)));
    Y = fft(sig .* win, NFFT);
    P1 = abs(Y(1:NFFT/2 + 1) / N_win);
    P1(2:end-1) = 2 * P1(2:end-1);
    f = Fs * (0:(NFFT/2)) / NFFT;
    mag_dB = 20 * log10(P1 + eps);
end
