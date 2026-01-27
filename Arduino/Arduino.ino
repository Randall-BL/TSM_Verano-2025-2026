#define FS 2000
#define ADC_PIN A0
#define OFFSET 400

#define F0 100              // Frecuencia fundamental
#define N (FS / F0)         // Retardo = 20 muestras

int buffer[N];
int index_buf = 0;

unsigned long Ts;

void setup() {
  Serial.begin(115200);
  Ts = 1000000UL / FS;

  // Inicializar buffer
  for (int i = 0; i < N; i++) {
    buffer[i] = 0;
  }
}

void loop() {
  static unsigned long t0 = 0;

  if (micros() - t0 >= Ts) {
    t0 += Ts;

    int adc = analogRead(ADC_PIN);

    // Señal sin offset
    int x = adc - OFFSET;

    // Valor retardado
    int x_delayed = buffer[index_buf];

    // Filtro de peine
    int y = x - x_delayed;

    // Guardar muestra actual
    buffer[index_buf] = x;
    index_buf++;
    if (index_buf >= N) index_buf = 0;

    // Enviar salida filtrada
    Serial.println(y);
  }
}
