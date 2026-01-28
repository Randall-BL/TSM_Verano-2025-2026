// =========================================================================
// TDM - Implementación en Arduino
// Filtros: Peine (50 Hz) + Pasa Bajas + Pasa Altas (Multitono)
// =========================================================================

// =========================================================================
// COEFICIENTES DE FILTROS
// =========================================================================

// --- FILTRO DE PEINE ---
const int M_comb = 80;  // fs/100 = 8000/100
float b_comb[] = {0.5, -0.5};
float x_comb[81] = {0};  // Buffer circular para M+1 muestras
int idx_comb = 0;

// --- FILTRO PASA BAJO BUTTERWORTH 3° ORDEN ---
float b_lp[] = {0.000065, 0.000194, 0.000194, 0.000065};
float a_lp[] = {1.0, -2.9389, 2.8815, -0.9425};
float x_lp[4] = {0};
float y_lp[4] = {0};

// --- FILTRO PASA ALTAS BUTTERWORTH 3° ORDEN ---
float b_hp[] = {0.9391, -2.8173, 2.8173, -0.9391};
float a_hp[] = {1.0, -2.8744, 2.7565, -0.8819};
float x_hp[4] = {0};
float y_hp[4] = {0};

// =========================================================================
// CONFIGURACIÓN
// =========================================================================
const int pinADC = A0;
float Vref = 5.0;
int adcResolution = 1023;

void setup() {
  Serial.begin(115200);
  analogReference(DEFAULT);
  
  // Inicializar buffers
  for(int i = 0; i < 81; i++) x_comb[i] = 0;
  for(int i = 0; i < 4; i++) {
    x_lp[i] = 0;
    y_lp[i] = 0;
    x_hp[i] = 0;
    y_hp[i] = 0;
  }
}

// =========================================================================
// FUNCIONES DE FILTRADO
// =========================================================================

// --- FILTRO DE PEINE ---
float filtro_peine(float x_in) {
  x_comb[idx_comb] = x_in;
  
  int idx_retrasado = (idx_comb - M_comb + 81) % 81;
  float y_out = b_comb[0] * x_comb[idx_comb] + b_comb[1] * x_comb[idx_retrasado];
  
  idx_comb = (idx_comb + 1) % 81;
  return y_out;
}

// --- FILTRO PASA BAJO (IIR Butterworth 3° orden) ---
float filtro_pasaBajo(float x_in) {
  // Desplazar buffers
  for(int i = 3; i > 0; i--) {
    x_lp[i] = x_lp[i-1];
    y_lp[i] = y_lp[i-1];
  }
  
  x_lp[0] = x_in;
  
  // Ecuación de diferencias
  y_lp[0] = b_lp[0]*x_lp[0] + b_lp[1]*x_lp[1] + b_lp[2]*x_lp[2] + b_lp[3]*x_lp[3]
          - a_lp[1]*y_lp[1] - a_lp[2]*y_lp[2] - a_lp[3]*y_lp[3];
  
  return y_lp[0];
}

// --- FILTRO PASA ALTAS (IIR Butterworth 3° orden) ---
float filtro_pasaAltas(float x_in) {
  // Desplazar buffers
  for(int i = 3; i > 0; i--) {
    x_hp[i] = x_hp[i-1];
    y_hp[i] = y_hp[i-1];
  }
  
  x_hp[0] = x_in;
  
  // Ecuación de diferencias
  y_hp[0] = b_hp[0]*x_hp[0] + b_hp[1]*x_hp[1] + b_hp[2]*x_hp[2] + b_hp[3]*x_hp[3]
          - a_hp[1]*y_hp[1] - a_hp[2]*y_hp[2] - a_hp[3]*y_hp[3];
  
  return y_hp[0];
}

// =========================================================================
// LOOP PRINCIPAL
// =========================================================================
void loop() {
  // Leer ADC
  int valorADC = analogRead(pinADC);
  float x_entrada = (valorADC / (float)adcResolution) * Vref;
  
  // Aplicar filtro de peine primero
  float y_peine = filtro_peine(x_entrada);
  
  // Aplicar pasa bajas al peine (para extraer 50 Hz)
  float y_final = filtro_pasaBajo(y_peine);
  
  // Aplicar pasa altas al peine (para extraer multitono)
  float y_alta = filtro_pasaAltas(y_peine);
  
  // Enviar datos por serial
  Serial.print(x_entrada, 4);
  Serial.print(",");
  Serial.print(y_peine, 4);
  Serial.print(",");
  Serial.print(y_final, 4);
  Serial.print(",");
  Serial.println(y_alta, 4);
  
  delay(1);  // Aprox. 1 kHz (ajustar según necesites)
}
