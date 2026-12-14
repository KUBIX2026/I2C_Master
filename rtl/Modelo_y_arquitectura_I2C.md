# Implementación RTL e integración del periférico I²C Master con FemtoRV32

> Material de apoyo para la sustentación del proyecto KUBIX.

## 1. Objetivo

Se desarrolló un periférico maestro I²C en Verilog para que el
procesador FemtoRV32 pueda comunicarse con dispositivos externos,
especialmente una memoria EEPROM. El procesador solicita operaciones
mediante registros mapeados en memoria (MMIO); el hardware ejecuta la
secuencia del protocolo y devuelve datos y estados.

## 2. Arquitectura RTL

La implementación se organiza en tres módulos:

``` text
FemtoRV32
   |
Bus del SoC / MMIO
   |
perip_i2c.v
Adaptador del bus
   |
peripheral_i2c.v
Banco de registros CSR
   |
i2c_master_core.v
FSM + datapath + temporización
   |
SCL / SDA
   |
EEPROM externa
```

## 3. Responsabilidad de cada módulo

### 3.1 `perip_i2c.v` --- Adaptador del bus

Conecta el bus general del SoC con la interfaz interna del periférico.

-   Recibe `clk`, `reset`, `cs`, `addr`, `d_in`, `rd`, `wr` y `wmask`.
-   Valida que el offset corresponda a `0x0000`, `0x0004`, `0x0008` o
    `0x000C`.
-   Acepta escrituras de palabra completa (`wmask == 4'hF`).
-   Rechaza escrituras al registro `STATUS`.
-   Evita aceptar una lectura y escritura simultáneas.
-   Registra el dato de lectura en `d_out`.

Este módulo adapta y valida los accesos; no genera las transiciones del
protocolo I²C.

### 3.2 `peripheral_i2c.v` --- Banco de registros CSR

Traduce los accesos del procesador en comandos y parámetros para el
núcleo I²C. También permite consultar estados y datos recibidos.

    Offset Registro      Función
  -------- ------------- ---------------------------------------------
    `0x00` `CTRL`        Comandos y dirección del esclavo
    `0x04` `STATUS`      Indicadores de estado
    `0x08` `DATA`        Escritura del byte TX y lectura del byte RX
    `0x0C` `PRESCALER`   Configuración de temporización

Al escribir en `CTRL`, el módulo genera `cmd_strobe`, un pulso de un
ciclo que avisa al núcleo que hay un nuevo comando.

Campos relevantes: - `CTRL[5:0]`: bits de comando. - `CTRL[14:8]`:
dirección de esclavo de siete bits; se actualiza cuando `CTRL[0]`
solicita START. - `DATA[7:0]`: byte transmitido o último byte
recibido. - `PRESCALER[15:0]`: divisor de temporización.

El prescaler se inicializa en `62`, indicado en el código como
aproximadamente 100 kHz con reloj de 25 MHz.

El registro `STATUS` contiene: \| Bit \| Indicador \| Significado \|
\|---:\|---\|---\| \| 0 \| `READY` \| Controlador disponible \| \| 1 \|
`BUS_HOLD` \| Transacción/bus retenido \| \| 2 \| `DONE` \| Operación
completada \| \| 3 \| `ACK_ERR` \| Se detectó NACK \|

### 3.3 `i2c_master_core.v` --- Núcleo maestro

Ejecuta el protocolo I²C. Recibe comandos, dirección, datos y prescaler;
controla SCL/SDA y devuelve el byte recibido y el estado.

La FSM implementa nueve estados:

  Estado               Función
  -------------------- ------------------------------------------
  `ST_IDLE`            Espera una orden
  `ST_START`           Genera START
  `ST_REP_START`       Genera START repetido
  `ST_SEND_BYTE`       Transmite ocho bits
  `ST_CHECK_ACK`       Comprueba ACK/NACK
  `ST_HOLD`            Mantiene la transacción para otra orden
  `ST_READ_BYTE`       Recibe ocho bits
  `ST_SEND_ACK_NACK`   El maestro confirma o termina la lectura
  `ST_STOP`            Genera STOP

El datapath utiliza `shift_reg` para transmitir, `rx_shift` para
reconstruir el byte recibido, `rx_data` para conservarlo, `bit_cnt` para
contar bits, `presc_cnt` para dividir el reloj y `phase` para
seleccionar la subfase.

Cada periodo SCL se divide en cuatro fases: - `Q0`: SCL bajo; cambio
seguro de SDA. - `Q1`: SCL bajo; tiempo de establecimiento. - `Q2`: SCL
alto; muestreo de SDA y ACK/NACK. - `Q3`: SCL alto; cierre del bit y
condiciones START/STOP.

### Open-Drain y clock stretching

SCL y SDA son puertos `inout`. El núcleo fuerza un cero o libera la
línea a alta impedancia (`Z`); el nivel alto se obtiene mediante
resistencias pull-up externas. El código sincroniza las entradas SCL/SDA
con dos flip-flops y contempla la espera cuando el esclavo mantiene SCL
en bajo (*clock stretching*).

## 4. Relación entre los módulos

1.  FemtoRV32 realiza una escritura MMIO.
2.  El decodificador del SoC activa `cs` y entrega dirección, dato y
    controles.
3.  `perip_i2c.v` valida dirección, operación y máscara.
4.  `peripheral_i2c.v` actualiza el registro; al escribir `CTRL`, genera
    `cmd_strobe`.
5.  `i2c_master_core.v` interpreta el comando y ejecuta la secuencia
    I²C.
6.  El núcleo transmite o recibe por SCL/SDA y actualiza el estado.
7.  El procesador consulta `STATUS` o `DATA` mediante una lectura MMIO.

En síntesis: **el adaptador valida el acceso, el banco de registros
traduce el acceso en comandos y el núcleo ejecuta el protocolo**.

## 5. Integración con FemtoRV32 mediante MMIO

MMIO (*Memory-Mapped I/O*) permite controlar el periférico leyendo y
escribiendo direcciones del mapa del SoC.

La integración requiere: - Decodificar la región asignada al I²C y
activar `cs`. - Conectar dirección, datos, lectura, escritura y máscara
a `perip_i2c`. - Incorporar `d_out` al camino de retorno/multiplexor de
lectura. - Conectar los puertos físicos SCL y SDA a los pines de la
plataforma.

En el fragmento de `perip_i2c.v` suministrado, el comentario identifica
la región `0x00460000–0x0046FFFF`. Los registros se seleccionan mediante
los offsets `0x0000`, `0x0004`, `0x0008` y `0x000C`.

> Antes de la sustentación, confirmar que el `SOC.v` de la versión final
> decodifica esa misma región y conecta correctamente `cs`. La dirección
> efectiva depende de la versión integrada del SoC.

## 6. Qué mostrar durante la exposición

1.  Diagrama de arquitectura: FemtoRV32 → adaptador → CSR → núcleo →
    EEPROM.
2.  `perip_i2c.v`: validación de direcciones, permisos y lectura
    registrada.
3.  `peripheral_i2c.v`: mapa de registros, `cmd_strobe` e instancia del
    núcleo.
4.  `i2c_master_core.v`: FSM, prescaler, fases Q0--Q3 y Open-Drain.
5.  `SOC.v`: decodificación MMIO, selección del periférico y retorno de
    datos.

## 7. Guion oral breve

"Después de definir el comportamiento y la arquitectura, implementamos
el periférico en tres módulos. `perip_i2c` adapta y valida los accesos
del bus del SoC. `peripheral_i2c` contiene los registros de control,
estado, datos y prescaler; cuando el procesador escribe un comando
genera un pulso `cmd_strobe`. Finalmente, `i2c_master_core` ejecuta la
operación mediante una máquina de estados, contadores y registros de
desplazamiento, controlando SCL y SDA.

La conexión con FemtoRV32 se realiza mediante MMIO. El procesador accede
a los registros usando direcciones del mapa del SoC; el decodificador
selecciona el periférico y el multiplexor devuelve los datos leídos.
Así, el procesador solicita la operación, los registros configuran el
controlador y el núcleo realiza la comunicación I²C."

## 8. Archivos relacionados

-   `rtl/perip_i2c.v` --- adaptador del bus.
-   `rtl/peripheral_i2c.v` --- registros CSR y conexión con el núcleo.
-   `rtl/i2c_master_core.v` --- FSM, datapath y control del bus.
-   `SOC.v` --- decodificación MMIO e integración en el SoC.
-   `firmware/` --- control desde software C.
-   `diagramas/` --- modelo, arquitectura y secuencias.
