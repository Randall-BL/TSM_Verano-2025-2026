/*
 * Proyecto Taller de Señales Mixtas
 * Osciloscopio y Filtrado Digital
 * CODIGO ACTUALIZADO CON COEFICIENTES DE OCTAVE (Fs = 8000Hz)
 */

// --- CONFIGURACIÓN ---
// IMPORTANTE: Se ajustó a 8000Hz porque tus datos de Octave (M=80) 
// indican que los filtros fueron calculados para esta frecuencia.
#define FS 8000             
#define ADC_PIN A0          // Entrada Analógica
#define PWM_PIN 3           // Salida Analógica (PWM)
#define OFFSET 400          // Ajustar según tu hardware (punto medio de la señal)
#define OFFSET_OUT 128      // Offset para centrar la salida PWM (128 es aprox 2.5V)

// --- PARAMETROS FILTRO DE PEINE ---
#define F_FUNDAMENTAL 100   
#define N_COMB (FS / F_FUNDAMENTAL) // Resultado: 80 muestras

// --- VARIABLES GLOBALES ---
int buffer_comb[N_COMB];    // Buffer circular para el filtro de peine
int index_comb = 0;
unsigned long Ts_us;        // Periodo de muestreo en microsegundos

// --- COEFICIENTES FILTROS IIR (Desde tu Octave) ---

// 1. Filtro Paso Bajo (LPF) Orden 1
// b = [0.086130, 0.000000], a = [1, -0.913870]
const float b0_lp = 0.086130; 
const float b1_lp = 0.000000; 
const float a1_lp = -0.913870; 
float w_lp_prev = 0; // Variable de estado w[n-1]

// 2. Filtro Paso Alto (HPF) Orden 1
// b = [0.876139, -0.876139], a = [1, -0.752278]
const float b0_hp = 0.876139;
const float b1_hp = -0.876139; 
const float a1_hp = -0.752278; 
float w_hp_prev = 0; // Variable de estado w[n-1]


void setup() {
  // Velocidad alta para soportar el muestreo
  Serial.begin(500000); 
  pinMode(PWM_PIN, OUTPUT);
  
  Ts_us = 1000000UL / FS;

  // Limpiar buffer
  for (int i = 0; i < N_COMB; i++) {
    buffer_comb[i] = 0;
  }
}

void loop() {
  static unsigned long t0 = 0;
  unsigned long currentMicros = micros();

  // Control estricto del tiempo de muestreo (125 us para 8kHz)
  if (currentMicros - t0 >= Ts_us) {
    t0 = currentMicros;

    // --- 1. ADQUISICIÓN ---
    int adc_raw = analogRead(ADC_PIN);
    
    // Quitar Offset para trabajar con señal centrada en 0
    float x = (float)(adc_raw - OFFSET); 

    // --- 2. FILTRO DE PEINE (Elimina 100Hz y armónicos) ---
    // y[n] = x[n] - x[n-80]
    float x_delayed = (float)buffer_comb[index_comb];
    float y_comb = x - x_delayed;
    
    // Actualizar buffer circular
    buffer_comb[index_comb] = (int)x;
    index_comb++;
    if (index_comb >= N_COMB) index_comb = 0;

    // --- 3. FILTRO PASO BANDA (Cascada LPF -> HPF) ---
    // Estructura Forma Directa II (Ec 1 y 2 del PDF)
    
    // ETAPA A: Paso Bajo (LPF)
    // w[n] = input - a1*w[n-1]
    float w_lp = x - (a1_lp * w_lp_prev);
    // y[n] = b0*w[n] + b1*w[n-1]
    float y_lp = (b0_lp * w_lp) + (b1_lp * w_lp_prev);
    
    w_lp_prev = w_lp; // Guardar estado para siguiente ciclo

    // ETAPA B: Paso Alto (HPF) - Entrada es la salida del LPF (y_lp)
    // w[n] = input - a1*w[n-1]
    float w_hp = y_lp - (a1_hp * w_hp_prev);
    // y[n] = b0*w[n] + b1*w[n-1]
    float y_bandpass = (b0_hp * w_hp) + (b1_hp * w_hp_prev);
    
    w_hp_prev = w_hp; // Guardar estado

    // --- 4. SALIDAS ---
    
    // A) Salida PWM (Acondicionada de nuevo a rango 0-255)
    // Se suma OFFSET_OUT para volver a hacerlo positivo
    int pwm_out = (int)(y_bandpass) + OFFSET_OUT; 
    
    // Saturación de seguridad
    if (pwm_out > 255) pwm_out = 255;
    if (pwm_out < 0) pwm_out = 0;
    analogWrite(PWM_PIN, pwm_out);

    // B) Salida Serial Plotter
    // Azul: Original | Rojo: Salida Peine | Verde: Salida 50Hz (Bandpass)
    Serial.print(x);            
    Serial.print(",");
    Serial.print(y_comb);       
    Serial.print(",");
    Serial.println(y_bandpass); 
  }
}