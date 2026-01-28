/*
 * Proyecto Taller de Señales Mixtas - Versión Final
 * fs = 2500 Hz
 * Visualización: Entrada | Peine | Pasa-bajo | Pasa-altas
 * Filtro de Peine (100 Hz)
 * Filtro Pasa Bajo Butterworth 3º orden (50 Hz)
 * Filtro Pasa Altas Butterworth 6º orden (Multitono)
 */
#define FS 2500
#define ADC_PIN A0
#define PWM_PIN 3
#define OFFSET_ADC 335
#define OFFSET_PWM 128

// =================================================
// FILTRO DE PEINE
// =================================================
#define M 25
float comb_buffer[M];
int comb_index = 0;

// =================================================
// FILTRO PASA BAJO BUTTERWORTH 3º ORDEN
// =================================================
const float b_lp[4] = {
  9.6540e-06,
  2.8962e-05,
  2.8962e-05,
  9.6540e-06
};
const float a_lp[4] = {
  1.0000,
 -2.9136,
  2.8309,
 -0.9172
};
float x_lp[4] = {0, 0, 0, 0};
float y_lp[4] = {0, 0, 0, 0};

// =================================================
// FILTRO PASA ALTAS BUTTERWORTH 6º ORDEN
// =================================================
const float b_hp[7] = {
  0.8857,
 -5.3140,
  13.2851,
 -17.7135,
  13.2851,
 -5.3140,
  0.8857
};
const float a_hp[7] = {
  1.0000,
 -5.7572,
  13.8155,
 -17.6874,
  12.7416,
 -4.8969,
  0.7844
};
float x_hp[7] = {0, 0, 0, 0, 0, 0, 0};
float y_hp[7] = {0, 0, 0, 0, 0, 0, 0};

unsigned long Ts_us;

// =================================================
// SETUP
// =================================================
void setup() {
  Serial.begin(115200);
  pinMode(PWM_PIN, OUTPUT);
  Ts_us = 1000000UL / FS;
  
  for (int i = 0; i < M; i++) {
    comb_buffer[i] = 0;
  }
}

// =================================================
// LOOP PRINCIPAL
// =================================================
void loop() {
  static unsigned long t0 = 0;
  
  if (micros() - t0 >= Ts_us) {
    t0 += Ts_us;
    
    // 1. ENTRADA ADC
    float x = (float)(analogRead(ADC_PIN) - OFFSET_ADC);
    
    // 2. FILTRO DE PEINE
    float x_delayed = comb_buffer[comb_index];
    float y_comb = x_delayed - x;
    comb_buffer[comb_index] = x;
    comb_index = (comb_index + 1) % M;
    
    // 3. FILTRO PASA BAJO (aplicado al peine)
    for (int i = 3; i > 0; i--) {
      x_lp[i] = x_lp[i-1];
      y_lp[i] = y_lp[i-1];
    }
    x_lp[0] = y_comb;
    y_lp[0] =
        b_lp[0]*x_lp[0] +
        b_lp[1]*x_lp[1] +
        b_lp[2]*x_lp[2] +
        b_lp[3]*x_lp[3]
      - a_lp[1]*y_lp[1]
      - a_lp[2]*y_lp[2]
      - a_lp[3]*y_lp[3];
    float y_final = y_lp[0];
    
    // 4. FILTRO PASA ALTAS 6º ORDEN (aplicado al peine)
    for (int i = 6; i > 0; i--) {
      x_hp[i] = x_hp[i-1];
      y_hp[i] = y_hp[i-1];
    }
    x_hp[0] = y_comb;
    y_hp[0] =
        b_hp[0]*x_hp[0] +
        b_hp[1]*x_hp[1] +
        b_hp[2]*x_hp[2] +
        b_hp[3]*x_hp[3] +
        b_hp[4]*x_hp[4] +
        b_hp[5]*x_hp[5] +
        b_hp[6]*x_hp[6]
      - a_hp[1]*y_hp[1]
      - a_hp[2]*y_hp[2]
      - a_hp[3]*y_hp[3]
      - a_hp[4]*y_hp[4]
      - a_hp[5]*y_hp[5]
      - a_hp[6]*y_hp[6];
    float y_alta = y_hp[0];
    
    // 5. SALIDA PWM (usando pasa bajo)
    int pwm_val = (int)(y_final * 2.0) + OFFSET_PWM;
    if (pwm_val > 255) pwm_val = 255;
    if (pwm_val < 0)   pwm_val = 0;
    analogWrite(PWM_PIN, pwm_val);
    
    // 6. SALIDA SERIAL (ENTRADA | PEINE | PASA-BAJO | PASA-ALTAS)
    Serial.print(x);
    Serial.print(",");
    Serial.print(y_comb);
    Serial.print(",");
    Serial.print(y_final);
    Serial.print(",");
    Serial.println(y_alta);
  }
}
