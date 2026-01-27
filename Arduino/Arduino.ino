/*
 * Proyecto Taller de Señales Mixtas
 * Osciloscopio y Filtrado Digital
 * * Cumplimiento de requerimientos:
 * 1. Muestreo a 10kHz.
 * 2. Filtro de Peine para eliminar armónicos de 100Hz[cite: 51].
 * 3. Filtros IIR (Estructura Fig 2) para aislar 50Hz[cite: 54, 56].
 * 4. Salida PWM y Serial.
 */

// --- CONFIGURACIÓN ---
#define FS 10000            // Frecuencia de muestreo 10 kHz 
#define ADC_PIN A0          // Entrada Analógica
#define PWM_PIN 3           // Salida Analógica (PWM) 
#define OFFSET 400          // Tu valor de calibración de cero (Hardware)
#define OFFSET_OUT 128      // Offset para la salida PWM (mitad de 255)

// --- PARAMETROS FILTRO DE PEINE ---
#define F_FUNDAMENTAL 100   // Frecuencia a eliminar (100Hz)
#define N_COMB (FS / F_FUNDAMENTAL) // Retardo para 100Hz @ 10kHz = 100 muestras

// --- VARIABLES GLOBALES ---
int buffer_comb[N_COMB];    // Buffer circular para el filtro de peine
int index_comb = 0;
unsigned long Ts_us;        // Periodo de muestreo en microsegundos

// --- VARIABLES FILTROS IIR (ESTRUCTURA FIGURA 2) ---
// Se usan floats para mantener precisión en las ecuaciones de diferencia
// Coeficientes calculados aprox para FS=10kHz. 
// NOTA: Para sintonía fina, usar los valores exactos que te dé Octave.

// Filtro Paso Bajo (LPF) - Corte aprox 70Hz
float w_lp_prev = 0;
// Ejemplo coeficientes LPF (ajustar según diseño en Octave)
const float b0_lp = 0.042; 
const float b1_lp = 0.042; 
const float a1_lp = -0.916; 

// Filtro Paso Alto (HPF) - Corte aprox 30Hz
float w_hp_prev = 0;
// Ejemplo coeficientes HPF (ajustar según diseño en Octave)
const float b0_hp = 0.98;
const float b1_hp = -0.98; 
const float a1_hp = -0.96; 


void setup() {
  // Se aumenta la velocidad serial porque 10kHz genera muchos datos
  // Asegúrate de poner el monitor serial a 500000 o 115200
  Serial.begin(500000); 
  pinMode(PWM_PIN, OUTPUT);
  
  Ts_us = 1000000UL / FS;

  // Inicializar buffer a 0
  for (int i = 0; i < N_COMB; i++) {
    buffer_comb[i] = 0;
  }
}

void loop() {
  static unsigned long t0 = 0;
  unsigned long currentMicros = micros();

  // Control de tiempo de muestreo estricto
  if (currentMicros - t0 >= Ts_us) {
    t0 = currentMicros;

    // 1. ADQUISICIÓN
    int adc_raw = analogRead(ADC_PIN);
    
    // Acondicionamiento: Quitar Offset para trabajar en torno a 0
    // x[n] actual
    float x = (float)(adc_raw - OFFSET); 

    // ---------------------------------------------------------
    // 2. FILTRO DE PEINE (Elimina múltiplos de 100Hz)
    // y_comb[n] = x[n] - x[n-N]
    // ---------------------------------------------------------
    float x_delayed = (float)buffer_comb[index_comb];
    float y_comb = x - x_delayed;
    
    // Actualizar buffer circular
    buffer_comb[index_comb] = (int)x;
    index_comb++;
    if (index_comb >= N_COMB) index_comb = 0;

    // ---------------------------------------------------------
    // 3. FILTRO PASO BANDA (Cascada LPF + HPF) para 50Hz
    // Implementación de Ec (1) y (2) del PDF [cite: 55, 56]
    // ---------------------------------------------------------
    
    // ETAPA A: Paso Bajo (LPF)
    // w[n] = x[n] - a1*w[n-1]  (Ec 1)
    float w_lp = x - (a1_lp * w_lp_prev);
    // y_lp[n] = b0*w[n] + b1*w[n-1] (Ec 2)
    float y_lp = (b0_lp * w_lp) + (b1_lp * w_lp_prev);
    // Guardar estado
    w_lp_prev = w_lp;

    // ETAPA B: Paso Alto (HPF) - Toma la salida del LPF como entrada
    // w[n] = x_in[n] - a1*w[n-1]
    float w_hp = y_lp - (a1_hp * w_hp_prev);
    // y_out[n] = b0*w[n] + b1*w[n-1]
    float y_bandpass = (b0_hp * w_hp) + (b1_hp * w_hp_prev);
    // Guardar estado
    w_hp_prev = w_hp;


    // ---------------------------------------------------------
    // 4. SALIDAS (Visualización y PWM)
    // ---------------------------------------------------------
    
    // Salida PWM (Escoger cual señal ver en el osciloscopio físico)
    // Sumamos offset para que el PWM pueda generar la parte negativa de la onda
    int pwm_out = (int)(y_bandpass) + OFFSET_OUT; 
    
    // Saturación para evitar overflow en PWM (0-255)
    if (pwm_out > 255) pwm_out = 255;
    if (pwm_out < 0) pwm_out = 0;
    analogWrite(PWM_PIN, pwm_out);

    // Salida Serial para "Serial Plotter"
    // Formato: Original, Peine, Banda50Hz
    // Nota: A 10kHz, imprimir mucho texto puede saturar.
    // Si se traba, imprime solo una variable o baja la frecuencia de envío.
    
    Serial.print(x);            // Azul
    Serial.print(",");
    Serial.print(y_comb);       // Rojo
    Serial.print(",");
    Serial.println(y_bandpass); // Verde
  }
}