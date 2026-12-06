## 1. Modelo y Arquitectura del Sistema (Criterio C2)

### 1.1 Diagrama de flujo de alto nivel. 
<img width="577" height="1202" alt="Diagrama flujo-I2C_Master_Flowchart drawio (3)" src="https://github.com/user-attachments/assets/b1c9b4f8-bcb7-4731-a5c5-e9f10ac89890" />

**Figura 1. Diagrama de flujo general protocolo I2C.**

### 1.2 Diagrama de bloques general.

El siguiente diagrama representa la integración del controlador I²C Master dentro de la arquitectura del sistema, mostrando la conexión entre el procesador, la interfaz CSR, el núcleo de comunicación y los dispositivos esclavos externos.

<img width="736" height="477" alt="Captura desde 2026-10-05 05-35-00" src="https://github.com/user-attachments/assets/8f54781b-395f-4de5-840c-a57e91b409fa" />

Fuente de (a): Example of Single-Master Transmit/Receive Using I2C Bus Interface. https://www.renesas.com/en/document/dst/ipdatasheetd-6i2c?srsltid=AYCX9vLh13SW_b_1LoOmPjjA_okOy-O2Uos2ZTlyrLFNmu5KJe_EcAlm. abril 2010


1.3. bloque de caja negra.

El controlado I2C recibe comandos, datos y parámetros de configuración desde el bloque CSR, ejecuta las operaciones de lectura y escritura según el protocolo I²C y devuelve los datos recibidos y la información de estado al procesador.

<img width="828" height="456" alt="ASMdatapath-Página-9" src="https://github.com/user-attachments/assets/9facccb9-21de-4507-9176-2be5cb6e35d1" />




### 1.3.1. Entradas del controlador

#### Señales de sincronización y control

| Señal | Ancho | Descripción |
|---|---|---|
| `clk` | 1 bit | Sincroniza la lógica interna del controlador. |
| `reset` | 1 bit | Inicializa la máquina de estados y los registros internos. |
| `cmd_start` | 1 bit | Solicita iniciar una comunicación. |
| `cmd_write` | 1 bit | Solicita una operación de escritura. |
| `cmd_read` | 1 bit | Solicita una operación de lectura. |
| `cmd_stop` | 1 bit | Solicita finalizar la comunicación. |

#### Señales de datos y configuración

| Señal | Ancho | Descripción |
|---|---|---|
| `slave_addr` | 7 bits | Dirección del dispositivo esclavo. |
| `rw` | 1 bit | Define la operación: escritura (0) o lectura (1). |
| `tx_byte` | 8 bits | Byte que será transmitido al dispositivo esclavo. |
| `prescaler` | Según implementación | Configura la temporización del bus I²C. |

### 1.3.2. Salidas del controlador

#### Señales de control y estado

| Señal | Ancho | Descripción |
|---|---|---|
| `ready` | 1 bit | Indica que el controlador está disponible. |
| `done` | 1 bit | Indica que la operación ha finalizado. |
| `ack_err` | 1 bit | Indica la detección de una respuesta NACK. |
| `rx_valid` | 1 bit | Indica que hay un nuevo byte recibido disponible para el CSR. |

#### Señales de datos

| Señal | Ancho | Descripción |
|---|---|---|
| `rx_byte` | 8 bits | Contiene el byte recibido desde el esclavo. |

#### Señales de conexión al bus físico

| Señal | Ancho | Descripción |
|---|---|---|
| `sda_low` | 1 bit | Controla si el maestro fuerza SDA a nivel bajo o libera la línea. |
| `scl_low` | 1 bit | Controla si el maestro fuerza SCL a nivel bajo o libera la línea. |

1.4. Interfaz entre el procesador y los registros CSR

La comunicación entre el procesador y el periférico se realiza mediante un conjunto de señales que permiten seleccionar registros, transferir información y definir el tipo de operación solicitada.

<img width="1651" height="752" alt="ASMdatapath-CPU-CSR-I2C" src="https://github.com/user-attachments/assets/9998c20a-666f-4c4e-b112-b1113d44070f" />


### 1.4.1. Interfaz entre el procesador y los registros CSR

#### Señales de sincronización y selección

| Señal | Ancho | Descripción |
|---|---|---|
| `clk` | 1 bit | Señal de reloj que sincroniza el funcionamiento del periférico. |
| `reset` | 1 bit | Inicializa los registros y la lógica interna del periférico. |
| `cs_i2c` | 1 bit | Habilita la selección del periférico I²C desde el decodificador de direcciones. |

#### Señales de dirección y datos

| Señal | Ancho | Descripción |
|---|---|---|
| `mem_addr` | Según implementación | Indica la dirección del registro interno al que se desea acceder. |
| `mem_wdata` | Según implementación | Transporta los datos que el procesador desea escribir en los registros CSR. |
| `mem_rdata` | Según implementación | Transporta hacia el procesador los datos obtenidos al leer un registro CSR. |

#### Señales de control de acceso

| Señal | Ancho | Descripción |
|---|---|---|
| `mem_wr` | 1 bit | Habilita una operación de escritura en los registros CSR. |
| `mem_rd` | 1 bit | Habilita una operación de lectura de los registros CSR. |

## 1.5. Funcionamiento secuencial del controlador I²C Master

En esta sección se presentan los diagramas ASMD correspondientes a las operaciones de escritura y lectura del controlador I²C Master. Estos diagramas describen la secuencia de estados, las condiciones de transición y las operaciones que se ejecutan durante cada proceso.

### 1.5.1. Secuencia de escritura

El proceso de escritura comienza cuando el controlador recibe la solicitud de inicio. Posteriormente, carga la dirección del dispositivo esclavo junto con el bit de escritura, genera la condición START y transmite la dirección bit a bit.

Después de verificar la respuesta ACK del esclavo, carga el byte de datos y realiza su transmisión. El controlador puede continuar enviando bytes mientras recibe nuevas solicitudes de escritura, mantener el bus ocupado o finalizar la comunicación mediante la condición STOP.

*Diagrama ASMD de escritura*

<img width="1591" height="1596" alt="ASMdatapath-I2C_escritura_ASM_datapath (1)" src="https://github.com/user-attachments/assets/15556227-f1af-4cc4-8a17-2d02e384d52b" />


### 3.2. Secuencia de lectura

El proceso de lectura comienza con la transmisión de la dirección del dispositivo esclavo y el bit de lectura. Una vez recibida la confirmación ACK, el controlador libera la línea SDA para permitir que el esclavo transmita los datos.

Los bits recibidos se almacenan progresivamente en el registro de desplazamiento. Al completar un byte, se verifica si se desea continuar la lectura o finalizarla mediante una respuesta ACK o NACK del maestro. Finalmente, se ejecuta la condición STOP cuando corresponde.

*Diagrama ASMD de lectura*

<img width="1597" height="1957" alt="ASMdatapath-I2C_lectura_ASM_datapath (1)" src="https://github.com/user-attachments/assets/8125924e-7815-489f-9c2b-f845fc1faddf" />


### 3.3. Señales de control y datos utilizadas en los diagramas

Las siguientes señales permiten coordinar las operaciones del controlador y la transferencia de información entre los bloques del Datapath.

#### Señales de control de registros y temporización

| Señal | Ancho | Descripción |
|---|---|---|
| q_tick | 1 bit | Indica que se ha cumplido el intervalo de temporización y permite avanzar en las fases de comunicación. |
| load_addr | 1 bit | Habilita la carga de la dirección del esclavo y el bit R/W en el registro D. |
| load_tx | 1 bit | Habilita la carga del byte que será transmitido en el registro D. |
| clear_index | 1 bit | Reinicia el contador de bits. |
| increment_index | 1 bit | Ordena incrementar el contador durante la transmisión o recepción. |
| shift_in | 1 bit | Habilita el desplazamiento de los bits recibidos en el registro rx_sh. |
| sample_ack | 1 bit | Habilita la captura del nivel de SDA para verificar la respuesta del esclavo. |

#### Señales del contador y selección de datos

| Señal | Ancho | Descripción |
|---|---|---|
| bit_index (i) | 3 bits* | Indica la posición del bit que se está transmitiendo o recibiendo. |
| last_bit | 1 bit | Indica que se ha completado la secuencia de ocho bits. |
| D_out[7:0] | 8 bits | Representa la salida del registro D hacia el multiplexor. |
| tx_bit | 1 bit | Contiene el bit seleccionado del registro D para su transmisión. |

#### Señales de selección de SDA y SCL

| Señal | Ancho | Descripción |
|---|---|---|
| sda_select | Según implementación | Controla la selección del comportamiento de la línea SDA, permitiendo conducirla a nivel bajo o liberarla. |
| scl_select | Según implementación | Controla la selección del comportamiento de la línea SCL, permitiendo conducirla a nivel bajo o liberarla. |
| sda_low | 1 bit | Ordena al buffer SDA conducir la línea a nivel bajo cuando está activa. |
| scl_low | 1 bit | Ordena al buffer SCL conducir la línea a nivel bajo cuando está activa. |

#### Señales de recepción y confirmación

| Señal | Ancho | Descripción |
|---|---|---|
| sda_in | 1 bit | Representa el nivel lógico presente en la línea SDA. |
| rx_sh[7:0] | 8 bits | Registro de desplazamiento que almacena progresivamente los bits recibidos. |
| rx_byte[7:0] | 8 bits | Contiene el byte recibido una vez completada su captura. |
| ack_bit | 1 bit | Almacena el nivel de SDA muestreado para determinar si el esclavo respondió ACK o NACK. |
| ack_error | 1 bit | Indica que se detectó una respuesta NACK del dispositivo esclavo. |

#### Señales de operación y control del bus

| Señal | Ancho | Descripción |
|---|---|---|
| CMD_rd | 1 bit | Indica una solicitud de lectura de un nuevo byte. |
| CMD_wr | 1 bit | Indica una solicitud de escritura de un nuevo byte. |
| CMD_stop | 1 bit | Indica una solicitud relacionada con la finalización de la comunicación. |
| bus_HOLD | 1 bit | Indica que el controlador mantiene ocupado el bus para continuar la comunicación sin generar una condición STOP. |
| ready | 1 bit | Indica que el controlador se encuentra disponible para recibir una operación. |














