% =========================================================================
% Proyecto TDM – Simulación completa con coeficientes para Arduino
% Multitono + 50 Hz | Acondicionamiento 0–5 V
% FILTRO PASA ALTAS para extraer multitono
% =========================================================================
clear all; close all; clc;
pkg load signal;

% =========================================================================
% 1. PARÁMETROS
% =========================================================================
fs = 8000;
t = 0:1/fs:1;

% =========================================================================
% 2. SEÑALES ORIGINALES (REALES)
% =========================================================================
f_multi = [100 200 300 400 500];
x_multitono = 0.25 * sum(sin(2*pi*f_multi'.*t),1) + 3;   % 500 mVpp + offset 3 V

f_seno = 50;
x_50 = 0.5 * sin(2*pi*f_seno*t);                        % 1 Vpp, offset 0 V

% =========================================================================
% 3. ELIMINACIÓN DE OFFSET (AC COUPLING)
% =========================================================================
x_multitono_ac = x_multitono - mean(x_multitono);
x_50_ac        = x_50        - mean(x_50);

% =========================================================================
% 4. SUMADOR ANALÓGICO (GANANCIAS)
% =========================================================================
x_sum = 0.5*x_multitono_ac + 1.0*x_50_ac;

% =========================================================================
% 5. OFFSET COMÚN + SATURACIÓN 0–5 V
% =========================================================================
x_5v = x_sum + 2.5;
x_5v(x_5v > 5) = 5;
x_5v(x_5v < 0) = 0;

% =========================================================================
% 6. FILTRO DE PEINE (extrae 50 Hz)
% =========================================================================
M = fs/100;
b_comb = 0.5 * [1 zeros(1,M-1) -1];
a_comb = 1;

y_comb = filter(b_comb, a_comb, x_5v);

% =========================================================================
% 7. FILTRO PASA ALTAS (extrae multitono) – ORDEN 3
% =========================================================================
fc_hp = 80;  % Frecuencia de corte en Hz (por encima de 50 Hz, por debajo de 100 Hz)
[b_hp, a_hp] = butter(3, fc_hp/(fs/2), 'high');
y_hp = filtfilt(b_hp, a_hp, x_5v);

% =========================================================================
% 8. FFTs
% =========================================================================
N = length(x_5v);
f = (0:N-1)*(fs/N);

Xmulti = fft(x_multitono);
X50    = fft(x_50);
Xsum   = fft(x_5v);
Xcomb  = fft(y_comb);
Xhp    = fft(y_hp);

% =========================================================================
% 9. GRÁFICAS
% =========================================================================
figure('Position',[50 50 1400 900])

subplot(5,2,1)
plot(t(1:800), x_multitono(1:800),'k'); grid on
title('Multitono original (offset 3 V)')

subplot(5,2,2)
plot(f(1:N/2), abs(Xmulti(1:N/2))/N,'k'); grid on
xlim([0 600])
title('FFT Multitono')

subplot(5,2,3)
plot(t(1:800), x_50(1:800),'b'); grid on
title('Seno 50 Hz')

subplot(5,2,4)
plot(f(1:N/2), abs(X50(1:N/2))/N,'b'); grid on
xlim([0 600])
title('FFT 50 Hz')

subplot(5,2,5)
plot(t(1:800), x_5v(1:800),'m'); grid on
title('Suma acondicionada (0–5 V)')

subplot(5,2,6)
plot(f(1:N/2), abs(Xsum(1:N/2))/N,'m'); grid on
xlim([0 600])
title('FFT Suma')

subplot(5,2,7)
plot(t(1:800), y_comb(1:800),'r'); grid on
title('Filtro de peine (extrae 50 Hz)')

subplot(5,2,8)
plot(f(1:N/2), abs(Xcomb(1:N/2))/N,'r'); grid on
xlim([0 600])
title('FFT Peine')

subplot(5,2,9)
plot(t(1:800), y_hp(1:800),'g'); grid on
title('Salida pasa altas (extrae multitono, 3er orden)')

subplot(5,2,10)
plot(f(1:N/2), abs(Xhp(1:N/2))/N,'g'); grid on
xlim([0 600])
title('FFT Pasa Altas')

% =========================================================================
% 10. COEFICIENTES PARA ARDUINO
% =========================================================================
disp('=================================================')
disp('COEFICIENTES PARA IMPLEMENTACIÓN EN ARDUINO')
disp('=================================================')

disp('--- FILTRO DE PEINE ---')
disp('b_comb = ')
disp(b_comb)
disp('a_comb = ')
disp(a_comb)

disp('--- FILTRO PASA ALTAS BUTTERWORTH 3° ORDEN ---')
disp('b_hp = ')
disp(b_hp)
disp('a_hp = ')
disp(a_hp)
