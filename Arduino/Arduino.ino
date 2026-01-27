/*
 * Proyecto Taller de Señales Mixtas - Versión Final
 * fs = 2500 Hz
 * Filtro de Peine (100 Hz) + Pasa Bajo Butterworth 4º orden (50 Hz)
 * Coeficientes obtenidos desde Octave
 */

#define FS 2500
#define ADC_PIN A0
#define PWM_PIN 3

#define OFFSET_ADC 335     // Offset ADC (ajustar experimentalmente)
#define OFFSET_PWM 128     // Centro del PWM (2.5 V aprox)

// ================= FILTRO DE PEINE =================
#define M 25               // fs / 100 Hz = 25
float comb_buffer[M];
int comb_index = 0;

// ================= FILTRO PASA BAJO 4º ORDEN =================
// Coeficientes desde Octave
const float b_lp[5] = {
  2.0580e-07,
  8.2320e-07,
  1.2348e-06,
  8.2320e-07,
  2.0580e-07
};

const float a_lp[5] = {
  1.0000,
 -3.8871,
  5.6677,
 -3.6738,
  0.8932
};

// Estados del filtro
float x_lp[5] = {0,0,0,0,0};
float y_lp[5] = {0,0,0,0,0};

unsigned long Ts_us;

void setup() {
  Serial.begin(115200);
  pinMode(PWM_PIN, OUTPUT);

  Ts_us = 1000000UL / FS;

  // Inicializar buffers
  for (int i = 0; i < M; i++) comb_buffer[i] = 0;
}

void loop() {
  static unsigned long t0 = 0;

  if (micros() - t0 >= Ts_us) {
    t0 += Ts_us;

    // =================================================
    // 1. ADQUISICIÓN ADC
    // =================================================
    float x = (float)(analogRead(ADC_PIN) - OFFSET_ADC);

    // =================================================
    // 2. FILTRO DE PEINE (NOTCH 100 Hz)
    // y[n] = x[n-M] - x[n]
    // =================================================
    float x_delayed = comb_buffer[comb_index];
    float y_comb = x_delayed - x;

    comb_buffer[comb_index] = x;
    comb_index = (comb_index + 1) % M;

    // =================================================
    // 3. FILTRO PASA BAJO 4º ORDEN (FORMA DIRECTA I)
    // =================================================
    // Desplazar muestras
    for (int i = 4; i > 0; i--) {
      x_lp[i] = x_lp[i-1];
      y_lp[i] = y_lp[i-1];
    }

    x_lp[0] = y_comb;

    // Ecuación del filtro
    y_lp[0] =
        b_lp[0]*x_lp[0] +
        b_lp[1]*x_lp[1] +
        b_lp[2]*x_lp[2] +
        b_lp[3]*x_lp[3] +
        b_lp[4]*x_lp[4]
      - a_lp[1]*y_lp[1]
      - a_lp[2]*y_lp[2]
      - a_lp[3]*y_lp[3]
      - a_lp[4]*y_lp[4];

    float y_final = y_lp[0];

    // =================================================
    // 4. SALIDA PWM
    // =================================================
    int pwm_val = (int)(y_final * 2.0) + OFFSET_PWM;

    if (pwm_val > 255) pwm_val = 255;
    if (pwm_val < 0)   pwm_val = 0;

    analogWrite(PWM_PIN, pwm_val);

    // =================================================
    // 5. MONITOREO SERIAL
    // =================================================
    Serial.println(y_final);
  }
}
