% =========================================================================
% Proyecto TDM - Análisis de Señal Multitono con Filtros Digitales
% Usando pkg signal y pkg control
% =========================================================================
clear all; close all; clc;

% Cargar paquetes necesarios
pkg load signal;
pkg load control;

% =========================================================================
% 1. PARÁMETROS Y GENERACIÓN DE SEÑAL MULTITONO
% =========================================================================
fs = 8000;              % Frecuencia de muestreo (Hz) - cumple Nyquist
t = 0:1/fs:1;          % Vector de tiempo (1 segundo)

% Frecuencias base del multitono
f1 = 50;   % Hz
f2 = 100;  % Hz
f3 = 150;  % Hz
f4 = 200;  % Hz
f5 = 250;  % Hz

% Señal multitono: y = sin(2πf1t) + sin(2πf2t) + ... + sin(2πf5t)
x_multitono = sin(2*pi*f1*t) + sin(2*pi*f2*t) + sin(2*pi*f3*t) + ...
              sin(2*pi*f4*t) + sin(2*pi*f5*t);

% Señal senoidal adicional: 1V, 0 offset, frecuencia = múltiplo de 50 (NO múltiplo de 100)
% Usamos 150 Hz (múltiplo de 50, pero NO de 100)
f_seno = 50;  % Hz - Cambia este valor a 50, 150, 250, 350, etc. (NO 100, 200, 300, 400)
A_seno = 1;    % Amplitud 1V
offset = 0;    % Offset 0

x_seno = A_seno * sin(2*pi*f_seno*t) + offset;

% SEÑAL DE ENTRADA FINAL = MULTITONO + SENOIDAL
x = x_multitono + x_seno;

% =========================================================================
% 2. VISUALIZACIÓN DE SEÑAL ORIGINAL
% =========================================================================
figure('Position', [100, 100, 1400, 900]);

subplot(4,3,1);
plot(t(1:800), x(1:800), 'b', 'LineWidth', 1.5);
grid on;
title(sprintf('Señal de Entrada: Multitono + Seno %.0fHz (primeros 100ms)', f_seno));
xlabel('Tiempo (s)');
ylabel('Amplitud');

% FFT de la señal original
N = length(x);
X = fft(x);
f = (0:N-1)*(fs/N);

subplot(4,3,2);
plot(f(1:N/2), abs(X(1:N/2))/N, 'b', 'LineWidth', 1.5);
grid on;
title(sprintf('Espectro - Señal Original (con componente %.0fHz)', f_seno));
xlabel('Frecuencia (Hz)');
ylabel('Magnitud');
xlim([0 300]);

% =========================================================================
% 3. FILTRO DE PEINE (Comb Filter) - Método Manual
% =========================================================================
% El filtro de peine elimina múltiplos de 100Hz
f0_comb = 100;  % Frecuencia fundamental a eliminar (Hz)
M = round(fs/f0_comb);  % Retardo en muestras

% Coeficientes del filtro de peine: H(z) = 1 - z^(-M)
b_comb = [1, zeros(1, M-1), -1];
a_comb = 1;

% Aplicar filtro de peine
y_comb = filter(b_comb, a_comb, x);

subplot(4,3,4);
plot(t(1:800), y_comb(1:800), 'r', 'LineWidth', 1.5);
grid on;
title('Filtro de Peine (elimina múltiplos de 100Hz)');
xlabel('Tiempo (s)');
ylabel('Amplitud');

% FFT del filtro de peine
Y_comb = fft(y_comb);

subplot(4,3,5);
plot(f(1:N/2), abs(Y_comb(1:N/2))/N, 'r', 'LineWidth', 1.5);
grid on;
title('Espectro - Sin armónicos de 100Hz');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud');
xlim([0 300]);

% Respuesta en frecuencia del filtro de peine
[H_comb, w_comb] = freqz(b_comb, a_comb, 1024, fs);

subplot(4,3,6);
plot(w_comb, 20*log10(abs(H_comb)), 'r', 'LineWidth', 1.5);
grid on;
title('Respuesta en Frecuencia - Filtro Peine');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud (dB)');
xlim([0 400]);

% =========================================================================
% 4. FILTRO PASABANDA PARA 50Hz (usando pkg signal)
% =========================================================================
% Diseño de filtro pasabanda Butterworth orden 4
fc_low = 45;    % Frecuencia inferior (Hz)
fc_high = 55;   % Frecuencia superior (Hz)
order_bp = 4;   % Orden del filtro

% Normalizar frecuencias
Wn = [fc_low fc_high]/(fs/2);

% Diseñar filtro Butterworth pasabanda
[b_bp, a_bp] = butter(order_bp, Wn, 'bandpass');

% Aplicar filtro
y_bp = filtfilt(b_bp, a_bp, x);  % Filtrado de fase cero

subplot(4,3,7);
plot(t(1:800), y_bp(1:800), 'g', 'LineWidth', 1.5);
grid on;
title('Filtro Pasabanda Butterworth en 50Hz');
xlabel('Tiempo (s)');
ylabel('Amplitud');

% FFT del filtro pasabanda
Y_bp = fft(y_bp);

subplot(4,3,8);
plot(f(1:N/2), abs(Y_bp(1:N/2))/N, 'g', 'LineWidth', 1.5);
grid on;
title('Espectro - Pasabanda 50Hz');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud');
xlim([0 300]);

% Respuesta en frecuencia
[H_bp, w_bp] = freqz(b_bp, a_bp, 1024, fs);

subplot(4,3,9);
plot(w_bp, 20*log10(abs(H_bp)), 'g', 'LineWidth', 1.5);
grid on;
title('Respuesta en Frecuencia - Pasabanda');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud (dB)');
xlim([0 300]);

% =========================================================================
% 5. FILTRO PASO BAJO DE ORDEN 1 (Método Manual)
% =========================================================================
fc_lp = 120;  % Frecuencia de corte (Hz)
wc_lp = 2*pi*fc_lp/fs;

% Coeficientes usando la transformación bilineal
alpha_lp = wc_lp/(1 + wc_lp);
b0_lp = alpha_lp;
b1_lp = 0;
a1_lp = -(1 - alpha_lp);

% Implementación manual del filtro
y_lp = zeros(size(x));
w_lp = zeros(size(x));

for n = 2:length(x)
    w_lp(n) = x(n) - a1_lp*w_lp(n-1);
    y_lp(n) = b0_lp*w_lp(n) + b1_lp*w_lp(n-1);
end

% Convertir a formato estándar para freqz
b_lp_std = [b0_lp, b1_lp];
a_lp_std = [1, a1_lp];

subplot(4,3,10);
plot(t(1:800), y_lp(1:800), 'm', 'LineWidth', 1.5);
grid on;
title('Filtro Paso Bajo Orden 1 (fc = 120Hz)');
xlabel('Tiempo (s)');
ylabel('Amplitud');

% FFT del filtro paso bajo
Y_lp = fft(y_lp);

subplot(4,3,11);
plot(f(1:N/2), abs(Y_lp(1:N/2))/N, 'm', 'LineWidth', 1.5);
grid on;
title('Espectro - Paso Bajo');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud');
xlim([0 300]);

% Respuesta en frecuencia
[H_lp, w_lp_freq] = freqz(b_lp_std, a_lp_std, 1024, fs);

subplot(4,3,12);
plot(w_lp_freq, 20*log10(abs(H_lp)), 'm', 'LineWidth', 1.5);
grid on;
title('Respuesta en Frecuencia - Paso Bajo');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud (dB)');
xlim([0 400]);

% =========================================================================
% 6. FILTRO PASO ALTO DE ORDEN 1 (Método Manual)
% =========================================================================
fc_hp = 180;  % Frecuencia de corte (Hz)
wc_hp = 2*pi*fc_hp/fs;

% Coeficientes para filtro paso alto
alpha_hp = 1/(1 + wc_hp);
b0_hp = alpha_hp;
b1_hp = -alpha_hp;
a1_hp = -(1 - wc_hp)/(1 + wc_hp);

% Implementación manual
y_hp = zeros(size(x));
w_hp = zeros(size(x));

for n = 2:length(x)
    w_hp(n) = x(n) - a1_hp*w_hp(n-1);
    y_hp(n) = b0_hp*w_hp(n) + b1_hp*w_hp(n-1);
end

% Convertir a formato estándar
b_hp_std = [b0_hp, b1_hp];
a_hp_std = [1, a1_hp];

% =========================================================================
% 7. FILTRO PASO ALTO - COMPLETAR ANÁLISIS
% =========================================================================
Y_hp = fft(y_hp);
[H_hp, w_hp_freq] = freqz(b_hp_std, a_hp_std, 1024, fs);

% =========================================================================
% 8. GRÁFICA COMBINADA: SEÑAL ORIGINAL + TODOS LOS FILTROS
% =========================================================================
figure('Position', [150, 150, 1400, 700]);

% Tiempo
subplot(2,2,1);
hold on;
plot(t(1:800), x(1:800), 'k', 'LineWidth', 2);
plot(t(1:800), y_comb(1:800), 'r', 'LineWidth', 1.2);
plot(t(1:800), y_bp(1:800), 'g', 'LineWidth', 1.2);
plot(t(1:800), y_lp(1:800), 'm', 'LineWidth', 1.2);
plot(t(1:800), y_hp(1:800), 'c', 'LineWidth', 1.2);
grid on;
legend('Original', 'Peine (sin 100Hz)', 'Pasabanda 50Hz', 'Paso Bajo', 'Paso Alto', ...
       'Location', 'eastoutside');
title(sprintf('Dominio del Tiempo: Señal Original (con %.0fHz) y Filtradas', f_seno));
xlabel('Tiempo (s)');
ylabel('Amplitud');
hold off;

% Frecuencia
subplot(2,2,2);
hold on;
plot(f(1:N/2), abs(X(1:N/2))/N, 'k', 'LineWidth', 2);
plot(f(1:N/2), abs(Y_comb(1:N/2))/N, 'r', 'LineWidth', 1.5);
plot(f(1:N/2), abs(Y_bp(1:N/2))/N, 'g', 'LineWidth', 1.5);
plot(f(1:N/2), abs(Y_lp(1:N/2))/N, 'm', 'LineWidth', 1.5);
plot(f(1:N/2), abs(Y_hp(1:N/2))/N, 'c', 'LineWidth', 1.5);
grid on;
legend('Original', 'Peine', 'Pasabanda 50Hz', 'Paso Bajo', 'Paso Alto', ...
       'Location', 'northeast');
title('Dominio de Frecuencia: Espectros');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud');
xlim([0 300]);
hold off;

% Respuesta en frecuencia de los filtros
subplot(2,2,3);
hold on;
plot(w_comb, 20*log10(abs(H_comb)), 'r', 'LineWidth', 2);
plot(w_bp, 20*log10(abs(H_bp)), 'g', 'LineWidth', 2);
plot(w_lp_freq, 20*log10(abs(H_lp)), 'm', 'LineWidth', 2);
plot(w_hp_freq, 20*log10(abs(H_hp)), 'c', 'LineWidth', 2);
grid on;
legend('Peine', 'Pasabanda 50Hz', 'Paso Bajo', 'Paso Alto', 'Location', 'southwest');
title('Respuesta en Frecuencia de los Filtros');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud (dB)');
xlim([0 400]);
ylim([-80 10]);
hold off;

% Zoom en región de interés (0-300 Hz)
subplot(2,2,4);
hold on;
plot(t(200:600), x(200:600), 'k', 'LineWidth', 1.5);
plot(t(200:600), y_comb(200:600), 'r', 'LineWidth', 1);
plot(t(200:600), y_bp(200:600), 'g', 'LineWidth', 1);
plot(t(200:600), y_lp(200:600), 'm', 'LineWidth', 1);
plot(t(200:600), y_hp(200:600), 'c', 'LineWidth', 1);
grid on;
legend('Original', 'Peine', 'Pasabanda 50Hz', 'Paso Bajo', 'Paso Alto', ...
       'Location', 'eastoutside');
title('Zoom Temporal (25-75 ms)');
xlabel('Tiempo (s)');
ylabel('Amplitud');
hold off;

% =========================================================================
% 9. INFORMACIÓN DEL SISTEMA
% =========================================================================
fprintf('\n========== CONFIGURACIÓN DE SEÑAL ==========\n');
fprintf('Señal de entrada = Multitono + Senoidal\n');
fprintf('  Frecuencias multitono: 50, 100, 150, 200, 250 Hz\n');
fprintf('  Señal senoidal adicional:\n');
fprintf('    - Frecuencia: %.0f Hz (múltiplo de 50, NO de 100)\n', f_seno);
fprintf('    - Amplitud: %.1f V\n', A_seno);
fprintf('    - Offset: %.1f V\n', offset);

fprintf('\n========== COEFICIENTES DE FILTROS ==========\n');
fprintf('\nFiltro Paso Bajo Orden 1:\n');
fprintf('  b = [%.6f, %.6f]\n', b0_lp, b1_lp);
fprintf('  a = [1, %.6f]\n', a1_lp);

fprintf('\nFiltro Paso Alto Orden 1:\n');
fprintf('  b = [%.6f, %.6f]\n', b0_hp, b1_hp);
fprintf('  a = [1, %.6f]\n', a1_hp);

fprintf('\nFiltro Pasabanda Butterworth (orden %d):\n', order_bp);
fprintf('  b = '); disp(b_bp);
fprintf('  a = '); disp(a_bp);

fprintf('\nFiltro de Peine:\n');
fprintf('  Retardo M = %d muestras\n', M);
fprintf('  Frecuencia eliminada = %d Hz (y sus múltiplos)\n', f0_comb);

fprintf('=============================================\n\n');
