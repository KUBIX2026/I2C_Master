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




### 2.1. Entradas del controlador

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

### 2.2. Salidas del controlador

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


### 1.4. Interfaz entre el procesador y los registros CSR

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






**Figura 3.2 Diagrama de estados del I²C Master.**





