%% PROYECTO TSM - PARTE OCTAVE
% Osciloscopio y filtrado digital
% - Modelado de señales
% - Filtro peine
% - Filtros paso bajo y paso alto de orden 1 (forma w[n], y[n])
% - Filtro selectivo para múltiplos de 50 Hz no múltiplos de 100 Hz

clear all; close all; clc;

%% Parámetros generales
fs   = 10000;          % Hz, muestreo mínimo pedido (>=10 kHz)
Ts   = 1/fs;
Tsim = 0.5;            % s, tiempo de simulación
t    = (0:Ts:Tsim-Ts)';

%% 1) Señal multitono (500 mVpp, offset 3 V, f0=100 Hz)
A_pp_total = 500e-3;                    % 500 mVpp
A_pk_total = A_pp_total/2;              % 250 mV pico
Ncomp      = 5;
A_comp     = A_pk_total/Ncomp;          % misma amplitud para las 5 componentes

f0     = 100;                            % Hz
f_mult = (1:5)*f0;                       % [100 200 300 400 500] Hz

x_mult = zeros(size(t));
for k = 1:Ncomp
    x_mult = x_mult + A_comp * sin(2*pi*f_mult(k)*t);
end
offset_mult = 3;                         % 3 V
x_mult = x_mult + offset_mult;

%% 2) Señal a filtrar (1 Vpp, offset 0, múltiplo de 50 Hz NO múltiplo de 100 Hz)
A_pp_filtrar = 1;                        % 1 Vpp
A_pk_filtrar = A_pp_filtrar/2;          % 0.5 V pico
f_sig = 150;                             % ejemplo: 150 Hz (3*50, no múltiplo de 100)

x_filtrar = A_pk_filtrar * sin(2*pi*f_sig*t);

%% 3) Señal total analógica (modelo ideal)
x_total_analog = x_mult + x_filtrar;

%% 4) Modelo de ADC (0-5 V, por ejemplo 10 bits)
Vmin  = 0;
Vmax  = 5;
Nbits = 10;
Qstep = (Vmax - Vmin)/(2^Nbits - 1);

% Saturar al rango 0-5 V
x_sat = min(max(x_total_analog, Vmin), Vmax);

% Cuantizar
x_adc = round((x_sat - Vmin)/Qstep) * Qstep + Vmin;

%% GRAFICAS: SEÑALES EN TIEMPO (en mV para la multitono)
idx = 1:round(0.05*fs);   % primeros 50 ms para ver bien

figure;
subplot(3,1,1);
plot(t(idx)*1e3, (x_mult(idx)-offset_mult)*1e3); grid on;
title('Señal multitono (500 mVpp, sin offset)');
xlabel('Tiempo [ms]');
ylabel('Amplitud [mV]');

subplot(3,1,2);
plot(t(idx)*1e3, x_filtrar(idx)*1e3); grid on;
title(['Señal a filtrar (1 Vpp, f = ' num2str(f_sig) ' Hz)']);
xlabel('Tiempo [ms]');
ylabel('Amplitud [mV]');

subplot(3,1,3);
plot(t(idx)*1e3, x_total_analog(idx)); grid on;
title('Señal total analógica (multitono + señal a filtrar)');
xlabel('Tiempo [ms]');
ylabel('Voltaje [V]');

%% 5) Espectro de la señal digitalizada
Nfft = 2^nextpow2(length(x_adc));
Xf   = fft(x_adc, Nfft);
faxis = (0:Nfft-1)*(fs/Nfft);

figure;
plot(faxis, abs(Xf)); xlim([0 1000]); grid on;
title('Espectro de la señal digitalizada (entrada a los filtros)');
xlabel('Frecuencia [Hz]');
ylabel('|X(f)|');

%% 6) FILTRO PEINE
% Idealmente elimina armónicos espaciados a F0=100 Hz
F0    = 100;                 % frecuencia básica del peine
Dcomb = round(fs/F0);        % retardo entero
b_comb = zeros(1, Dcomb+1);
b_comb(1)   = 1;
b_comb(end) = -1;
a_comb = 1;

y_comb = filter(b_comb, a_comb, x_adc);

% Comportamiento en tiempo (comparar entrada vs salida)
figure;
subplot(2,1,1);
plot(t(idx)*1e3, x_adc(idx)); grid on;
title('Entrada al filtro peine (x[n])');
xlabel('Tiempo [ms]');
ylabel('Voltaje [V]');

subplot(2,1,2);
plot(t(idx)*1e3, y_comb(idx)); grid on;
title('Salida del filtro peine (y[n])');
xlabel('Tiempo [ms]');
ylabel('Voltaje [V]');

% Espectro del filtro peine
Y_comb = fft(y_comb, Nfft);

figure;
plot(faxis, abs(Xf), 'b', faxis, abs(Y_comb), 'r'); xlim([0 1000]); grid on;
legend('Entrada','Salida');
title('Espectro: comportamiento del filtro peine');
xlabel('Frecuencia [Hz]');
ylabel('|X(f)|, |Y(f)|');

%% 7) FILTRO PASO BAJO Y PASO ALTO DE ORDEN 1 (FORMA w[n], y[n])
% Ecuaciones del enunciado:
%   w[n] = x[n] - a1*w[n-1]
%   y[n] = b0*w[n] + b1*w[n-1]
% Aquí se muestran ejemplos de PB y PH ajustando a1, b0, b1.

x = x_adc;          % entrada común
N = length(x);

% --- Paso bajo 1er orden: fc_pb ---
fc_pb  = 150;                     % Hz, ligeramente mayor que 100 Hz
alpha_pb = exp(-2*pi*fc_pb/fs);   % polo real
a1_pb  = -alpha_pb;
b0_pb  = 1 - alpha_pb;
b1_pb  = 0;

w_pb = zeros(N,1);
y_pb = zeros(N,1);

for n = 1:N
    if n == 1
        w_prev = 0;
    else
        w_prev = w_pb(n-1);
    end
    w_pb(n) = x(n) - a1_pb * w_prev;
    y_pb(n) = b0_pb * w_pb(n) + b1_pb * w_prev;
end

% --- Paso alto 1er orden: fc_ph ---
fc_ph  = 150;                     % Hz
alpha_ph = exp(-2*pi*fc_ph/fs);
a1_ph  = -alpha_ph;
% Realizamos un HP usando diferencia entre señal y salida de PB (estructura simple):
% pero para seguir la forma w,y, se puede diseñar un conjunto distinto;
% aquí se muestra una implementación directa de HP a partir del mismo alpha.
b0_ph  = (1+alpha_ph)/2;
b1_ph  = -(1+alpha_ph)/2;

w_ph = zeros(N,1);
y_ph = zeros(N,1);

for n = 1:N
    if n == 1
        w_prev = 0;
    else
        w_prev = w_ph(n-1);
    end
    w_ph(n) = x(n) - a1_ph * w_prev;
    y_ph(n) = b0_ph * w_ph(n) + b1_ph * w_prev;
end

% Visualización en tiempo: PB y PH
idx2 = 1:round(0.1*fs);   % 100 ms

figure;
subplot(3,1,1);
plot(t(idx2)*1e3, x(idx2)); grid on;
title('Entrada x[n]');
xlabel('Tiempo [ms]');
ylabel('Voltaje [V]');

subplot(3,1,2);
plot(t(idx2)*1e3, y_pb(idx2)); grid on;
title('Salida filtro paso bajo 1er orden');
xlabel('Tiempo [ms]');
ylabel('Voltaje [V]');

subplot(3,1,3);
plot(t(idx2)*1e3, y_ph(idx2)); grid on;
title('Salida filtro paso alto 1er orden');
xlabel('Tiempo [ms]');
ylabel('Voltaje [V]');

% Espectro PB vs PH
Y_pb = fft(y_pb, Nfft);
Y_ph = fft(y_ph, Nfft);

figure;
subplot(2,1,1);
plot(faxis, abs(Y_pb)); xlim([0 1000]); grid on;
title('Espectro salida filtro paso bajo 1er orden');
xlabel('Frecuencia [Hz]');
ylabel('|Y_{PB}(f)|');

subplot(2,1,2);
plot(faxis, abs(Y_ph)); xlim([0 1000]); grid on;
title('Espectro salida filtro paso alto 1er orden');
xlabel('Frecuencia [Hz]');
ylabel('|Y_{PH}(f)|');

%% 8) FILTRO SELECTIVO PARA UNA FRECUENCIA MULTIPLO DE 50 Hz (NO 100 Hz)
% Ej: 150 Hz. Usamos un biquad resonante (pasa banda angosto).

f0sel = f_sig;    % frecuencia central deseada
Qsel  = 10;       % calidad (ajusta ancho de banda)
w0    = 2*pi*f0sel/fs;
alpha = sin(w0)/(2*Qsel);

b0 =   alpha;
b1 =   0;
b2 =  -alpha;
a0 =   1 + alpha;
a1 =  -2*cos(w0);
a2 =   1 - alpha;

b_sel = [b0 b1 b2]/a0;
a_sel = [1  a1/a0  a2/a0];

y_sel = filter(b_sel, a_sel, x_adc);

idx3 = 1:round(0.1*fs);

figure;
subplot(2,1,1);
plot(t(idx3)*1e3, x_adc(idx3)); grid on;
title('Entrada al filtro selectivo');
xlabel('Tiempo [ms]');
ylabel('Voltaje [V]');

subplot(2,1,2);
plot(t(idx3)*1e3, y_sel(idx3)); grid on;
title(['Salida filtro selectivo en ' num2str(f0sel) ' Hz (múltiplo de 50 Hz, no 100 Hz)']);
xlabel('Tiempo [ms]');
ylabel('Voltaje [V]');

Y_sel = fft(y_sel, Nfft);

figure;
plot(faxis, abs(Xf), 'b', faxis, abs(Y_sel), 'r'); xlim([0 400]); grid on;
legend('Entrada','Salida');
title(['Espectro filtro selectivo (' num2str(f0sel) ' Hz)']);
xlabel('Frecuencia [Hz]');
ylabel('|X(f)|, |Y(f)|');

