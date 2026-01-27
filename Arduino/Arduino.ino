/*
 * Proyecto Taller de Señales Mixtas - Versión Final
 * fs = 2500 Hz
 * Visualización: Entrada | Peine | Pasa-bajo
 * Filtro de Peine (100 Hz)
 * Filtro Pasa Bajo Butterworth 3º orden (50 Hz)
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

    // 3. FILTRO PASA BAJO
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

    // 4. SALIDA PWM
    int pwm_val = (int)(y_final * 2.0) + OFFSET_PWM;
    if (pwm_val > 255) pwm_val = 255;
    if (pwm_val < 0)   pwm_val = 0;
    analogWrite(PWM_PIN, pwm_val);

    // 5. SALIDA SERIAL (ENTRADA | PEINE | PASA-BAJO)

    Serial.println(y_final);
  }
}
