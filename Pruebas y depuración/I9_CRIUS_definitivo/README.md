# I9 CRIUS — candidato integrado para flash
Base: RTL y driver del respaldo I2C_I6_validado (usados por I8), LPF y modelo del respaldo I8_PERSISTENCIA_VALIDADA. Los tres archivos del maestro, UART, CPU original, BRAM y driver se copian byte por byte. ORIGINAL.sha256 verifica su integridad. CPU compat solo para simulación (declaraciones adelantadas de I5). SoC diagnóstico dedicado: no incluye periféricos ajenos a esta prueba. No se modifica el repositorio original. No usa el I9 de la Pico.

## Compilar (sin programar)
Extraer en ~/Escritorio/I9_CRIUS y ejecutar `cd ~/Escritorio/I9_CRIUS/I9_CRIUS_definitivo; bash build.sh`. Requiere OSS CAD Suite y toolchain riscv64-unknown-elf. El script exige simulación integral, comparación exacta de TXD decodificada, síntesis y P&R antes de generar el marcador BUILD_OK. No realiza borrado ni programación. Resultados en build/. En el entorno de preparación solo se ha compilado el C con Clang/LLD; no están disponibles Icarus/Yosys/nextpnr/ecppack. No se asegura que el primer build pase.

## Conexiones (apagadas, niveles 3,3 V comprobados)
FT232RL exclusivo JTAG: TDI=5 TDO=4 TCK=7 TMS=6; 3 MHz para flash, 10 kHz para ER1 del usuario. CRIUS exclusivo recepción: RX a J1.1 C4 (TXD), GND común, TX sin conectar. J1.2 D4 reservado RXD. EEPROM SDA E3, SCL D3, conservar alimentación y pull-ups. No unir VCC de adaptadores ni conectar SDA/SCL directamente a UART.

## Solo después de aprobar build y revisar registros
`bash program_flash.sh` programa top_i9.bit en flash, solicita verify y conserva log. No borra AT24C256. Antes de enviar texto, `python3 host/control.py status` debe devolver estado 1 (ready) o 3 (done). Si falta firma o no está listo, parar. No reintentar escrituras a ciegas. Una vez identificado el puerto USB de CRIUS con `ls -l /dev/serial/by-id/`, iniciar `python3 host/monitor.py /dev/ttyUSBX | tee monitor_i9.log` en otra terminal. No usar el puerto FT232RL para UART.

`python3 host/control.py write 0x0200 'HOLA MUNDO'`
`python3 host/control.py read 0x0200 10`
Resultado objetivo: 48 4f 4c 41 20 4d 55 4e 44 4f. Cada byte genera su propia transacción, con espera de escritura 10 ms. Esto evita cruzar límites de página, a costa de rendimiento. No hay escritura automática al arrancar. Texto UTF-8, longitud de lectura en bytes. Si hay error parcial, los bytes anteriores pueden permanecer escritos. El lector usa los dos bytes de dirección (dummy write) pero no escribe payload. No hay protección especial de 0x0123; evitar esa dirección durante demo.

## Mapa privado I9
- UART 0x00400000 (DATA +8, CTRL/STATUS +16), 57600 8N1. I2C 0x00460000, offsets originales. Prescaler 249 nominal 25 kHz; no certificación de 2 MHz.
- Buzón 0x00490000: estado +0, secuencia +4, comando +8, payload +12, resultado +16. ER1 0x32; solicitud magic 4939434D, secuencia no cero, op 1 escritura/2 lectura en bits 31:16 y dirección en 15:0, payload byte. Respuesta magic 49394352, seq, estado 0/1/2/3, RC en bits 15:8 y dato en 7:0. Un comando en vuelo. Repetir secuencia anterior no ejecuta comando. No es un terminal UART de control ni un debug RISC-V estándar.
- Monitor 0x004A0000: reset captura escritura 1 a +0; lectura estado +0 (count[5:0], overflow[8]), eventos +4..+128. Observa niveles sincronizados SDA/SCL, START/Sr/STOP y 8 bits + ACK/NACK. Captura por byte lógico, max 32 eventos; firmware transmite después de transacción y antes de publicar respuesta, no streaming continuo. A=ACK, N=NACK. No es analizador de tiempos eléctricos ni monitor independiente externo. Error de overflow o UART timeout se reporta por JTAG. 

## Validación
Testbench usa señales de usuario JTAGG simuladas, modelo EEPROM I8 y decodificador del TXD real. Prueba dos bytes a ambos lados de límite de página, lectura sin payload, duplicado y dirección inválida. No simula TAP físico ni tiempo de escritura real del chip; quedan pendientes pruebas en placa, arranque flash, reset y persistencia. Si falla, compartir compile.log, sim.log, uart_sim.bin y/o synth.log/pnr_console.log; no programar bitstream. El borrado flash anterior se aceptó según Flash is blank; no se requiere repetirlo.
