# Cambios de integración I2

El parche contiene exclusivamente los cambios de hardware de I2 sobre la copia de referencia `digital_UN-main.zip`: SOC.v, SOC.lpf y Makefile. No incluye modificaciones posteriores de firmware (C4), ni la variante diagnóstica I6 (C6). Se conserva la autoría del código de origen del [repositorio digital_UN](https://github.com/cicamargoba/digital_UN).

El parche fue comprobado con `git apply --check` y aplicado a una copia temporal de los tres archivos originales; SOC.v y SOC.lpf resultaron idénticos a los del respaldo integrado. No se aplicó ningún cambio al repositorio personal del estudiante.

**No aplicar a la copia ya integrada y validada.** Para reproducir I2 en una copia limpia de la misma versión del repositorio docente, definir `C3` como la ruta absoluta de esta carpeta C3 y ejecutar desde la raíz del checkout de `digital_UN`:

```bash
git apply --check "$C3/integracion_soc/I2_soc.patch"
git apply "$C3/integracion_soc/I2_soc.patch"
mkdir -p basic_circuits/test_peripherals/rtl/cores/i2c
cp "$C3/codigo_verilog_testbench_waveform/"{i2c_master_core,peripheral_i2c,perip_i2c}.v basic_circuits/test_peripherals/rtl/cores/i2c/
cd basic_circuits/test_peripherals/rtl
make i2c_i2_synth
```

Ejecutar solo si la comprobación del parche termina correctamente y el destino no contiene trabajo local que pueda sobrescribirse. El comando usa las dependencias y el firmware de referencia del repositorio docente. La síntesis no programa FPGA. Los registros históricos corresponden al entorno original, no a una nueva ejecución de estas instrucciones.

La adaptación añade los puertos SDA/SCL, usa el slot inactivo `cs[7]`, conecta el dato de lectura I²C al mux y añade los tres módulos al Makefile. Restricciones físicas: SDA E3, SCL D3, LVCMOS33 con PULLMODE=UP. Las demás restricciones y bloques suministrados se conservan.
