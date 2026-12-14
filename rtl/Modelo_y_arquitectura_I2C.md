# Implementación e integración del periférico I²C Master

## 1. Arquitectura general

La implementación se divide en tres módulos:

| Módulo | Responsabilidad |
|---|---|
| `perip_i2c.v` | Adapta y valida las operaciones de lectura y escritura provenientes del SoC. |
| `peripheral_i2c.v` | Administra los registros de control, estado, datos y prescaler (CSR). |
| `i2c_master_core.v` | Ejecuta las operaciones del protocolo I²C y controla las líneas físicas `SCL` y `SDA`. |

## 2. Módulos RTL

### `perip_i2c.v` — Adaptador de bus

- Acepta los desplazamientos `0x0`, `0x4`, `0x8` y `0xC`.
- Valida selección, lectura/escritura y máscara de escritura.
- Solo permite escrituras de palabra completa (`wmask == 4'hF`).
- Rechaza escrituras al registro `STATUS` y operaciones simultáneas de lectura y escritura.
- Entrega al banco CSR las operaciones válidas y devuelve los datos al SoC.

### `peripheral_i2c.v` — Registros CSR

| Offset | Registro | Función |
|---|---|---|
| `0x0` | `CTRL` | Comandos START, STOP, WRITE, READ y SW_RST; también carga la dirección del esclavo. |
| `0x4` | `STATUS` | Indicadores READY, BUS_HOLD, DONE y ACK_ERR. |
| `0x8` | `DATA` | Dato para transmitir o byte recibido. |
| `0xC` | `PRESCALER` | Ajusta la temporización de SCL. |

`cmd_strobe` genera un pulso de un ciclo cuando se escribe `CTRL` para notificar al núcleo que hay un comando nuevo. La dirección del esclavo es de 7 bits y los datos son de 8 bits.

### `i2c_master_core.v` — Núcleo I²C

Máquina de estados de nueve estados:

`ST_IDLE`, `ST_START`, `ST_REP_START`, `ST_SEND_BYTE`, `ST_CHECK_ACK`, `ST_HOLD`, `ST_READ_BYTE`, `ST_SEND_ACK_NACK` y `ST_STOP`.

Elementos principales:
- `shift_reg` y `rx_shift`: desplazamiento de datos transmitidos y recibidos.
- `bit_cnt`: cuenta los bits del byte.
- `presc_cnt`: genera la temporización.
- `phase`: divide cada periodo de SCL en cuatro fases (`Q0`–`Q3`).
- `rx_data`: entrega el byte recibido.

Con `prescaler = 62` y reloj de entrada de 25 MHz:

\[
f_{SCL} = \frac{25\,MHz}{4(62+1)} \approx 99.2\,kHz
\]

Las líneas `SCL` y `SDA` usan Open-Drain: el núcleo conduce nivel bajo o libera la línea (`Z`); las resistencias pull-up proporcionan el nivel alto.

## 3. Integración con FemtoRV32 en `SOC.v`

La conexión con el procesador se realiza mediante **MMIO (Memory-Mapped I/O)**. En `SOC.v` se añadieron los siguientes elementos:

| Elemento añadido | Función |
|---|---|
| Puertos `inout i2c_scl` y `inout i2c_sda` | Exponen las líneas del controlador hacia los pines físicos de la FPGA. |
| `wire [31:0] i2c_dout` | Recibe el dato de lectura que entrega el periférico. |
| Instancia `perip_i2c i2c_0` | Conecta el adaptador I²C al bus del SoC. |
| Decodificación `16'h0046` | Asigna al I²C la región `0x00460000–0x0046FFFF`. |
| `cs[6]` | Selecciona la instancia I²C cuando se accede a esa región. |
| Entrada al mux `mem_rdata = i2c_dout` | Devuelve al procesador los datos leídos del periférico. |

### Conexión de la instancia

En `SOC.v`, la instancia `i2c_0` conecta:
- `clk` con el reloj del SoC.
- `reset` con `!cpu_resetn`.
- `cs` con `cs[6]`.
- `addr` con `mem_addr[15:0]` para entregar el offset interno.
- `d_in` con `mem_wdata`.
- `rd` y `wr` con las señales de lectura y escritura del bus.
- `wmask` con `mem_wmask`.
- `d_out` con `i2c_dout`.
- `scl` y `sda` con los puertos físicos `i2c_scl` e `i2c_sda`.

### Decodificación y retorno de lectura

El decodificador examina `mem_addr[31:16]`. Cuando encuentra `16'h0046`, activa la selección `cs = 10'b0001000000`; por eso la instancia recibe `cs[6]`.

En el multiplexor de lectura, cuando la selección corresponde a `10'b0001000000`, se asigna `mem_rdata = i2c_dout`. Así, los datos del periférico regresan al bus de lectura del FemtoRV32.

**Mapa de direcciones:** base I²C `0x00460000`; registros internos: `CTRL +0x0`, `STATUS +0x4`, `DATA +0x8` y `PRESCALER +0xC`.

### Recorrido de una operación

1. El procesador accede a una dirección de la región I²C.
2. El decodificador de `SOC.v` activa `cs[6]`.
3. `perip_i2c.v` valida la operación y el offset.
4. `peripheral_i2c.v` selecciona el registro correspondiente.
5. `i2c_master_core.v` ejecuta el comando y controla `SCL`/`SDA`.
6. Para una lectura, `i2c_dout` se selecciona en el mux y el dato vuelve al procesador por `mem_rdata`.

## 4. Archivos para mostrar

| Orden | Archivo | Parte que conviene señalar |
|---|---|---|
| 1 | `perip_i2c.v` | `valid_addr`, `valid_read` y `valid_write`. |
| 2 | `peripheral_i2c.v` | Registros CSR, selección por dirección y `cmd_strobe`. |
| 3 | `i2c_master_core.v` | Estados de la FSM, prescaler, fases y control Open-Drain. |
| 4 | `SOC.v` | Puertos `i2c_scl/i2c_sda`, señal `i2c_dout`, instancia `i2c_0`, decodificación `0x0046`, selección `cs[6]` y mux `mem_rdata`. |

**Idea clave:** `perip_i2c` valida el acceso, `peripheral_i2c` gestiona los registros, `i2c_master_core` ejecuta el protocolo y `SOC.v` integra el periférico al mapa MMIO y conecta sus señales al procesador y a los pines de la FPGA.
