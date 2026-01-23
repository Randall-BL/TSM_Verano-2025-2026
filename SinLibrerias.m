% =========================================================================
% Proyecto TDM - Análisis de Señal Multitono con Filtros Digitales
% =========================================================================
clear all; close all; clc;

% =========================================================================
% 1. PARÁMETROS Y GENERACIÓN DE SEÑAL MULTITONO
% =========================================================================
fs = 8000;              % Frecuencia de muestreo (Hz) - cumple Nyquist
t = 0:1/fs:1;          % Vector de tiempo (1 segundo)

% Frecuencias base
f1 = 50;   % Hz
f2 = 100;  % Hz
f3 = 150;  % Hz
f4 = 200;  % Hz
f5 = 250;  % Hz

% Señal multitono: y = sin(2πf1t) + sin(2πf2t) + ... + sin(2πf5t)
x = sin(2*pi*f1*t) + sin(2*pi*f2*t) + sin(2*pi*f3*t) + ...
    sin(2*pi*f4*t) + sin(2*pi*f5*t);

% =========================================================================
% 2. VISUALIZACIÓN DE SEÑAL ORIGINAL
% =========================================================================
figure('Position', [100, 100, 1200, 800]);

subplot(4,2,1);
plot(t(1:800), x(1:800), 'b', 'LineWidth', 1.5);
grid on;
title('Señal Multitono Original (primeros 100ms)');
xlabel('Tiempo (s)');
ylabel('Amplitud');

% FFT de la señal original
N = length(x);
X = fft(x);
f = (0:N-1)*(fs/N);

subplot(4,2,2);
plot(f(1:N/2), abs(X(1:N/2))/N, 'b', 'LineWidth', 1.5);
grid on;
title('Espectro de Frecuencia - Señal Original');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud');
xlim([0 300]);

% =========================================================================
% 3. FILTRO DE PEINE (Comb Filter)
% =========================================================================
% El filtro de peine elimina múltiplos de una frecuencia fundamental
% Para eliminar armónicos de 100Hz: H(z) = 1 - z^(-M)
% donde M = fs/f0

f0_comb = 100;  % Frecuencia fundamental a eliminar (Hz)
M = round(fs/f0_comb);  % Retardo en muestras

% Coeficientes del filtro de peine
b_comb = [1, zeros(1, M-1), -1];  % Numerador
a_comb = 1;                        % Denominador

% Aplicar filtro de peine
y_comb = filter(b_comb, a_comb, x);

subplot(4,2,3);
plot(t(1:800), y_comb(1:800), 'r', 'LineWidth', 1.5);
grid on;
title('Señal con Filtro de Peine (elimina múltiplos de 100Hz)');
xlabel('Tiempo (s)');
ylabel('Amplitud');

% FFT del filtro de peine
Y_comb = fft(y_comb);

subplot(4,2,4);
plot(f(1:N/2), abs(Y_comb(1:N/2))/N, 'r', 'LineWidth', 1.5);
grid on;
title('Espectro - Filtro de Peine (sin armónicos de 100Hz)');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud');
xlim([0 300]);

% =========================================================================
% 4. FILTRO DIGITAL PARA CAPTURAR 50Hz (no múltiplo de 100Hz)
% =========================================================================
% Filtro pasabanda centrado en 50Hz
% Ancho de banda estrecho para capturar solo 50Hz

fc = 50;        % Frecuencia central (Hz)
BW = 10;        % Ancho de banda (Hz)
r = 1 - (BW/2)/(fs/2);  % Radio del polo

% Coeficientes del filtro resonante (pasabanda)
theta = 2*pi*fc/fs;
b_bp = (1-r) * [1, 0, -1];
a_bp = [1, -2*r*cos(theta), r^2];

% Aplicar filtro pasabanda
y_bp = filter(b_bp, a_bp, x);

subplot(4,2,5);
plot(t(1:800), y_bp(1:800), 'g', 'LineWidth', 1.5);
grid on;
title('Filtro Digital Pasabanda en 50Hz');
xlabel('Tiempo (s)');
ylabel('Amplitud');

% FFT del filtro pasabanda
Y_bp = fft(y_bp);

subplot(4,2,6);
plot(f(1:N/2), abs(Y_bp(1:N/2))/N, 'g', 'LineWidth', 1.5);
grid on;
title('Espectro - Filtro Pasabanda 50Hz');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud');
xlim([0 300]);

% =========================================================================
% 5. FILTRO PASO BAJO DE ORDEN 1
% =========================================================================
% w[n] = x[n] - a1*w[n-1]
% y[n] = b0*w[n] + b1*w[n-1]

fc_lp = 120;  % Frecuencia de corte (Hz)
wc_lp = 2*pi*fc_lp/fs;  % Frecuencia angular normalizada

% Coeficientes para filtro paso bajo orden 1
% Método de diferencias hacia atrás (Backward Euler)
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

subplot(4,2,7);
plot(t(1:800), y_lp(1:800), 'm', 'LineWidth', 1.5);
grid on;
title('Filtro Paso Bajo Orden 1 (fc = 120Hz)');
xlabel('Tiempo (s)');
ylabel('Amplitud');

% FFT del filtro paso bajo
Y_lp = fft(y_lp);

subplot(4,2,8);
plot(f(1:N/2), abs(Y_lp(1:N/2))/N, 'm', 'LineWidth', 1.5);
grid on;
title('Espectro - Filtro Paso Bajo');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud');
xlim([0 300]);

% =========================================================================
% 6. FILTRO PASO ALTO DE ORDEN 1
% =========================================================================
fc_hp = 180;  % Frecuencia de corte (Hz)
wc_hp = 2*pi*fc_hp/fs;

% Coeficientes para filtro paso alto orden 1
alpha_hp = 1/(1 + wc_hp);
b0_hp = alpha_hp;
b1_hp = -alpha_hp;
a1_hp = -(1 - wc_hp)/(1 + wc_hp);

% Implementación manual del filtro
y_hp = zeros(size(x));
w_hp = zeros(size(x));

for n = 2:length(x)
    w_hp(n) = x(n) - a1_hp*w_hp(n-1);
    y_hp(n) = b0_hp*w_hp(n) + b1_hp*w_hp(n-1);
end

% =========================================================================
% 7. FIGURA ADICIONAL: COMPARACIÓN DE FILTROS
% =========================================================================
figure('Position', [150, 150, 1200, 600]);

subplot(2,2,1);
plot(t(1:800), y_hp(1:800), 'c', 'LineWidth', 1.5);
grid on;
title('Filtro Paso Alto Orden 1 (fc = 180Hz)');
xlabel('Tiempo (s)');
ylabel('Amplitud');

Y_hp = fft(y_hp);
subplot(2,2,2);
plot(f(1:N/2), abs(Y_hp(1:N/2))/N, 'c', 'LineWidth', 1.5);
grid on;
title('Espectro - Filtro Paso Alto');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud');
xlim([0 300]);

% Comparación de todas las señales filtradas
subplot(2,2,3);
hold on;
plot(t(1:400), y_comb(1:400), 'r', 'LineWidth', 1);
plot(t(1:400), y_bp(1:400), 'g', 'LineWidth', 1);
plot(t(1:400), y_lp(1:400), 'm', 'LineWidth', 1);
plot(t(1:400), y_hp(1:400), 'c', 'LineWidth', 1);
grid on;
legend('Peine', 'Pasabanda 50Hz', 'Paso Bajo', 'Paso Alto');
title('Comparación de Señales Filtradas');
xlabel('Tiempo (s)');
ylabel('Amplitud');
hold off;

subplot(2,2,4);
hold on;
plot(f(1:N/2), abs(Y_comb(1:N/2))/N, 'r', 'LineWidth', 1.5);
plot(f(1:N/2), abs(Y_bp(1:N/2))/N, 'g', 'LineWidth', 1.5);
plot(f(1:N/2), abs(Y_lp(1:N/2))/N, 'm', 'LineWidth', 1.5);
plot(f(1:N/2), abs(Y_hp(1:N/2))/N, 'c', 'LineWidth', 1.5);
grid on;
legend('Peine', 'Pasabanda 50Hz', 'Paso Bajo', 'Paso Alto');
title('Comparación de Espectros');
xlabel('Frecuencia (Hz)');
ylabel('Magnitud');
xlim([0 300]);
hold off;

% =========================================================================
% 8. MOSTRAR COEFICIENTES
% =========================================================================
fprintf('\n========== COEFICIENTES DE FILTROS ==========\n');
fprintf('\nFiltro Paso Bajo:\n');
fprintf('  b0 = %.6f, b1 = %.6f\n', b0_lp, b1_lp);
fprintf('  a1 = %.6f\n', a1_lp);

fprintf('\nFiltro Paso Alto:\n');
fprintf('  b0 = %.6f, b1 = %.6f\n', b0_hp, b1_hp);
fprintf('  a1 = %.6f\n', a1_hp);

fprintf('\nFiltro Pasabanda (50Hz):\n');
fprintf('  b = [%.6f, %.6f, %.6f]\n', b_bp);
fprintf('  a = [%.6f, %.6f, %.6f]\n', a_bp);
fprintf('=============================================\n\n');
