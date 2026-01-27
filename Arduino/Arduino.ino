/*
 * Proyecto Taller de Señales Mixtas - Versión Final con PWM
 * Frecuencia de Muestreo: 2500 Hz
 * Filtros: Peine (Notch 100Hz) y Pasabanda Cascada (50Hz)
 */

#define FS 2500
#define ADC_PIN A0
#define PWM_PIN 3         // Pin para la salida analógica (PWM)
#define OFFSET 335        // Ajustar según el centro de tu señal real
#define OFFSET_PWM 128    // Punto medio del PWM (0-255) para que la señal oscile en 2.5V

// --- FILTRO DE PEINE ---
#define M 25              // Ajustado: 2500Hz / 100Hz = 25 muestras
float buffer_comb[M];
int index_comb = 0;

// --- COEFICIENTES FILTROS IIR ---
// LPF
const float b0_lp = 0.086130, b1_lp = 0.000000, a1_lp = -0.913870; 
// HPF
const float b0_hp = 0.876139, b1_hp = -0.876139, a1_hp = -0.752278;

float w_lp_prev = 0, w_hp_prev = 0;
unsigned long Ts_us;

void setup() {
  Serial.begin(115200);
  pinMode(PWM_PIN, OUTPUT); // Configurar salida PWM
  
  Ts_us = 1000000UL / FS;
  for (int i = 0; i < M; i++) buffer_comb[i] = 0;
}

void loop() {
  static unsigned long t0 = 0;
  if (micros() - t0 >= Ts_us) {
    t0 += Ts_us;

    // 1. ADQUISICIÓN
    float x = (float)(analogRead(ADC_PIN) - OFFSET);

    // 2. FILTRO DE PEINE
    float x_delayed = buffer_comb[index_comb];
    float y_comb = (x_delayed - x); 
    buffer_comb[index_comb] = x;
    index_comb = (index_comb + 1) % M;

    // 3. FILTRO PASABANDA EN CASCADA (50Hz)
    float w_lp = x - (a1_lp * w_lp_prev);
    float y_lp = b0_lp * w_lp; 
    w_lp_prev = w_lp;

    float w_hp = y_lp - (a1_hp * w_hp_prev);
    float y_final = ((b0_hp * w_hp) + (b1_hp * w_hp_prev));
    w_hp_prev = w_hp;

    // 4. SALIDA PWM (Conversión de float a 0-255)
    // El multiplicador (2.0) es una ganancia para que la señal se vea más grande. 
    // Ajusta ese valor según necesites.
    int pwm_val = (int)(y_final * 2.0) + OFFSET_PWM;

    // Limitador (Saturación) para no salir del rango 0-255
    if (pwm_val > 255) pwm_val = 255;
    if (pwm_val < 0)   pwm_val = 0;

    analogWrite(PWM_PIN, pwm_val);

    // 5. VISUALIZACIÓN SERIAL
    //Serial.print(x);      // Azul
    //Serial.print(",");
    //Serial.print(y_comb); // Rojo
    //Serial.print(",");
    //Serial.println(y_final); // Verde
    Serial.println(y_final);
  }
}
