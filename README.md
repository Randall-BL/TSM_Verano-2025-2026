# Osciloscopio y filtrado digital

Proyecto del curso Taller de Señales Mixtas (verano 2025-2026), Instituto Tecnológico de Costa Rica. Una señal multitono se modela y se filtra primero en GNU Octave, y luego los filtros se implementan en tiempo real en un Arduino.

> Respaldo de [ChrisRC7/TSM_Verano-2025-2026](https://github.com/ChrisRC7/TSM_Verano-2025-2026) con su historial completo.

## Archivos

| Archivo | Contenido |
|---|---|
| `modelado2_proyecto_osciloscopio.m` | Modelado de la señal multitono (500 mVpp, offset de 3 V, f0 = 100 Hz), filtro peine, filtros paso bajo y paso alto de orden 1, y filtro selectivo para múltiplos de 50 Hz que no son múltiplos de 100 Hz |
| `ConLibrerias.m` | Simulación con el paquete `signal` de Octave; calcula los coeficientes para el Arduino, con un paso alto para extraer el multitono |
| `SinLibrerias.m` | El mismo análisis sin bibliotecas (50, 100, 150 y 200 Hz, muestreo a 8 kHz) |
| `Arduino/Arduino.ino` | Filtrado en tiempo real a 2500 Hz: lee el ADC, aplica un filtro peine (M = 25) y filtros Butterworth paso bajo y paso alto de tercer orden, y saca el resultado por PWM hacia un filtro activo con LM358 |

## Equipo

Randall-BL, ChrisRC7 y Andresmr17. Randall hizo el filtrado del ADC con salida PWM, el paso alto para extraer el multitono y la simulación de la señal para el Arduino.
