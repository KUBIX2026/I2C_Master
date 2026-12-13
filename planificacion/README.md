# Planificación del proyecto — Digital 1 (Subgrupo I²C Master & EEPROM)

## El grupo de trabajo esta conformado por:

- `Elkin Arley Herrera Herrera: https://github.com/eherrerah-sudo/Elkin-Herrera-
- `Samuel Mauricio Zambrano Rodriguez: https://githttps://github.com/mecatronizhub.com/mecatroniz
- `Juan Felipe Prado Gordillo: https://githttps://github.com/mecatronizhub.com/mecatroniz
- `Gabriel Camilo Roa: https://github.com/rbgabriel72

## Herramienta y flujo de trabajo

Este documento centraliza la planificación, asignación de responsables, dependencias y criterios de verificación del subgrupo en el repositorio.

### Convenciones de estado
- `Pendiente`: Tarea aún no iniciada.
- `En desarrollo`: Tarea actualmente en ejecución.
- `Bloqueada`: Tarea detenida a la espera de una dependencia.
- `Terminada`: Tarea cerrada con evidencia verificable y vinculada mediante *Pull Request* o ruta en el repositorio.

---

## 1. Vista de Seguimiento

| ID | Tarea | Responsable | Inicio | Entrega | Dependencias | Estado | Evidencia / Pull Request |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **T-01** | Especificaciones y restricciones (consulta general del protocolo I²C) | Equipo | Semana 3 | Semana 5 | Ninguna | Terminada | Ver en `/docs/` |
| **T-02** | Caracterización modos de operación EEPROM (periférico) | Elkin | Semana 3 | Semana 5 | T-01 | Terminada | Ver en `/docs/` |
| **T-03** | Diagrama de alto nivel | Equipo | Semana 3 | Semana 5 | T-01, T-02 | Terminada | Ver en `/docs/diagrams/` |
| **T-04** | Diagrama bloque de caja negra | Elkin / Gabriel | Semana 6 | Semana 8 | T-03 | Terminada | Ver en `/docs/diagrams/` |
| **T-05** | Interfaz entre el procesador y los registros CSR | Elkin | Semana 6 | Semana 8 | T-03, T-04 | Terminada | Ver en `/docs/` |
| **T-06** | Diagrama ASMD de escritura | Gabriel / Elkin | Semana 6 | Semana 8 | T-04, T-05 | Terminada | Ver en `/docs/diagrams/` |
| **T-07** | Diagrama ASMD de lectura | Elkin / Gabriel | Semana 6 | Semana 8 | T-04, T-05 | Terminada | Ver en `/docs/diagrams/` |
| **T-08** | Diagrama de activación de señales – Escritura | Elkin / Samuel | Semana 6 | Semana 8 | T-06 | Terminada | Ver en `/docs/diagrams/` |
| **T-09** | Diagrama de activación de señales – Lectura | Elkin / Samuel | Semana 6 | Semana 8 | T-07 | Terminada | Ver en `/docs/diagrams/` |
| **T-10** | Diagrama de interconexión Controller–Datapath | Juan / Elkin | Semana 6 | Semana 8 | T-06, T-07 | Terminada | Ver en `/docs/diagrams/` |
| **T-11** | Diagrama interno del Datapath | Elkin | Semana 6 | Semana 8 | T-10 | Terminada | Ver en `/docs/diagrams/` |
| **T-12** | Diagrama de estados del controlador I²C Master | Juan | Semana 11 | Semana 11 | T-06, T-07, T-10 | Terminada | Ver en `/docs/diagrams/` |
| **T-13** | Animaciones diagramas, Datapath–ASM | Juan | Semana 11 | Semana 11 | T-11, T-12 | Terminada | Ver en `/docs/animations/` |
| **T-14** | Sintetización y organización código Verilog | Samuel | Semana 9 | Semana 12 | T-05, T-10, T-11 | Terminada | Ver en `/rtl/` |
| **T-15** | Verificación, pruebas y depuración | Elkin / Samuel | Semana 11 | Semana 12 | T-14 | Terminada | Ver en `/tb/` |
| **T-16** | Integración hardware-software | Samuel | Semana 14 | Semana 14 | T-05, T-15 | En desarrollo | `/sw/` *(Pendiente PR)* |
| **T-17** | Integración y funcionamiento del sistema | Equipo | Semana 14 | Semana 14 | T-15, T-16 | Pendiente | `/docs/` *(Pendiente PR)* |
| **T-18** | Organización y documentación en GitHub | Equipo | Semana 3 | Semana 14 | Ninguna | Terminada | `README.md` y ramas |

---

## 2. Vista de Cronograma (Roadmap por Semanas)

| Tarea | Sem 3 | Sem 4 | Sem 5 | Sem 6 | Sem 7 | Sem 8 | Sem 9 | Sem 10 | Sem 11 | Sem 12 | Sem 13 | Sem 14 |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **T-01** Especificaciones protocolo I²C | ✅ | ✅ | ✅ | | | | | | | | | |
| **T-02** Caracterización EEPROM | ✅ | ✅ | ✅ | | | | | | | | | |
| **T-03** Diagrama de alto nivel | ✅ | ✅ | ✅ | | | | | | | | | |
| **T-04** Diagrama caja negra | | | | ✅ | ✅ | ✅ | | | | | | |
| **T-05** Interfaz procesador–CSR | | | | ✅ | ✅ | ✅ | | | | | | |
| **T-06** Diagrama ASMD escritura | | | | ✅ | ✅ | ✅ | | | | | | |
| **T-07** Diagrama ASMD lectura | | | | ✅ | ✅ | ✅ | | | | | | |
| **T-08** Activación señales – Escritura | | | | ✅ | ✅ | ✅ | | | | | | |
| **T-09** Activación señales – Lectura | | | | ✅ | ✅ | ✅ | | | | | | |
| **T-10** Interconexión Controller–Datapath | | | | ✅ | ✅ | ✅ | | | | | | |
| **T-11** Diagrama interno Datapath | | | | ✅ | ✅ | ✅ | | | | | | |
| **T-14** Sintetización y código Verilog | | | | | | | ✅ | ✅ | ✅ | ✅ | | |
| **T-12** Diagrama estados I²C Master | | | | | | | | | ✅ | | | |
| **T-13** Animaciones Datapath–ASM | | | | | | | | | ✅ | | | |
| **T-15** Verificación, pruebas y depuración | | | | | | | | | ✅ | ✅ | | |
| **T-16** Integración hardware–software | | | | | | | | | | | | 🟨 |
| **T-17** Integración y funcionamiento sistema | | | | | | | | | | | | ⬜ |
| **T-18** Organización y doc. en GitHub | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |

> **Leyenda:** ✅ Terminada · 🟨 En desarrollo · ⬜ Pendiente

---

## 3. Especificación detallada de tareas

### [T-01] Especificaciones y restricciones (consulta general del protocolo) — `Terminada`
- **Responsable:** Equipo
- **Periodo:** Semana 3 – Semana 5
- **Dependencias:** Ninguna
- **Descripción:** Consulta técnica del protocolo I²C (tiempos de setup/hold, frecuencias estándar/rápida, condiciones START/STOP, ACK/NACK y direccionamiento de 7 bits) y definición de restricciones del proyecto.
- **Criterios de aceptación:** Documento técnico aprobado por el subgrupo con parámetros eléctricos/temporales y restricciones de reloj definidas.
- **Evidencia:** Documento técnico subido en `/docs/`.

### [T-02] Caracterización modos de operación EEPROM (periférico) — `Terminada`
- **Responsable:** Elkin
- **Periodo:** Semana 3 – Semana 5
- **Dependencias:** T-01
- **Descripción:** Análisis de la hoja de datos de la memoria EEPROM periférica: tramas de escritura (Byte Write, Page Write), lectura (Current Address, Random Read, Sequential Read) y tiempo de ciclo de escritura ($t_{WR}$).
- **Criterios de aceptación:** Tramas y tiempos de espera documentados sin ambigüedades respecto a bytes de control y direcciones.
- **Evidencia:** Documento de caracterización subido en `/docs/`.

### [T-03] Diagrama de alto nivel — `Terminada`
- **Responsable:** Equipo
- **Periodo:** Semana 3 – Semana 5
- **Dependencias:** T-01, T-02
- **Descripción:** Diseño del diagrama arquitectónico general mostrando la interacción entre procesador, registros CSR, controlador maestro I²C y memoria EEPROM.
- **Criterios de aceptación:** Identificación clara de buses de datos, señales de control, relojes y dominios hardware/software.
- **Evidencia:** Archivo editable e imagen (PNG/SVG) subidos en `/docs/diagrams/`.

### [T-04] Diagrama bloque de caja negra — `Terminada`
- **Responsable:** Elkin / Gabriel
- **Periodo:** Semana 6 – Semana 8
- **Dependencias:** T-03
- **Descripción:** Definición de entradas, salidas, anchos de palabra y dirección de cada puerto del módulo top-level del periférico I²C Master.
- **Criterios de aceptación:** Todos los puertos (reloj, reset, bus hacia procesador, líneas SDA/SCL open-drain) nombrados según la convención del equipo.
- **Evidencia:** Diagrama de caja negra y tabla de puertos en `/docs/diagrams/`.

### [T-05] Interfaz entre el procesador y los registros CSR — `Terminada`
- **Responsable:** Elkin
- **Periodo:** Semana 6 – Semana 8
- **Dependencias:** T-03, T-04
- **Descripción:** Diseño del mapa de memoria de los registros de Control y Estado (CSR): control, estado (busy, error ACK), datos TX/RX, dirección del esclavo y divisor de frecuencia.
- **Criterios de aceptación:** Mapa de bits completo con permisos (R/W, RO, W1C) y valores de reset definidos.
- **Evidencia:** Tabla de registros CSR documentada en `/docs/`.

### [T-06] Diagrama ASMD de escritura — `Terminada`
- **Responsable:** Gabriel / Elkin
- **Periodo:** Semana 6 – Semana 8
- **Dependencias:** T-04, T-05
- **Descripción:** Elaboración del diagrama ASMD para las transacciones de escritura hacia la EEPROM (START, dirección + W, ACK, dirección interna, datos y STOP).
- **Criterios de aceptación:** Estados, condiciones de salto y transferencias entre registros del datapath representados ciclo a ciclo.
- **Evidencia:** Diagrama ASMD editable e imagen en `/docs/diagrams/`.

### [T-07] Diagrama ASMD de lectura — `Terminada`
- **Responsable:** Elkin / Gabriel
- **Periodo:** Semana 6 – Semana 8
- **Dependencias:** T-04, T-05
- **Descripción:** Elaboración del diagrama ASMD para transacciones de lectura (escritura dummy de dirección interna, Repeated START, lectura de byte y NACK/STOP).
- **Criterios de aceptación:** Manejo correcto del cambio de sentido en SDA y generación de Repeated START.
- **Evidencia:** Diagrama ASMD editable e imagen en `/docs/diagrams/`.

### [T-08] Diagrama de activación de señales – Escritura — `Terminada`
- **Responsable:** Elkin / Samuel
- **Periodo:** Semana 6 – Semana 8
- **Dependencias:** T-06
- **Descripción:** Cronograma temporal detallando el estado de las señales internas de control y líneas físicas SDA/SCL durante una operación de escritura.
- **Criterios de aceptación:** Coincidencia exacta entre los estados del ASMD de escritura y los flancos de SCL/SDA.
- **Evidencia:** Diagrama de tiempos subido en `/docs/diagrams/`.

### [T-09] Diagrama de activación de señales – Lectura — `Terminada`
- **Responsable:** Elkin / Samuel
- **Periodo:** Semana 6 – Semana 8
- **Dependencias:** T-07
- **Descripción:** Cronograma temporal detallando la activación de señales de control, liberación de SDA para lectura del esclavo y muestreo de bits.
- **Criterios de aceptación:** Coincidencia exacta entre los estados del ASMD de lectura y los tiempos de muestreo en alto de SCL.
- **Evidencia:** Diagrama de tiempos subido en `/docs/diagrams/`.

### [T-10] Diagrama de interconexión Controller–Datapath — `Terminada`
- **Responsable:** Juan / Elkin
- **Periodo:** Semana 6 – Semana 8
- **Dependencias:** T-06, T-07
- **Descripción:** Trazado de las señales de control (comandos desde la FSM) y señales de estado/banderas (flags desde el Datapath hacia la FSM).
- **Criterios de aceptación:** Todas las señales de control y banderas conectadas y con nombres consistentes con los diagramas ASMD.
- **Evidencia:** Diagrama de interconexión subido en `/docs/diagrams/`.

### [T-11] Diagrama interno del Datapath — `Terminada`
- **Responsable:** Elkin
- **Periodo:** Semana 6 – Semana 8
- **Dependencias:** T-10
- **Descripción:** Diseño RTL de los componentes internos de la ruta de datos (registros de desplazamiento TX/RX, contadores de bits, generador de SCL, multiplexores y buffers tri-estado).
- **Criterios de aceptación:** Todos los bloques combinacionales y secuenciales con anchos de palabra y señales de habilitación definidos.
- **Evidencia:** Esquemático detallado del Datapath subido en `/docs/diagrams/`.

### [T-12] Diagrama de estados del controlador I²C Master — `Terminada`
- **Responsable:** Juan
- **Periodo:** Semana 11
- **Dependencias:** T-06, T-07, T-10
- **Descripción:** Consolidación de la máquina de estados finitos (FSM) unificada del controlador maestro I²C integrando escritura, lectura y manejo de NACK.
- **Criterios de aceptación:** FSM sin estados muertos (deadlocks), con estado de reset seguro y cobertura total de transiciones.
- **Evidencia:** Diagrama de estados consolidado subido en `/docs/diagrams/`.

### [T-13] Animaciones diagramas, Datapath–ASM — `Terminada`
- **Responsable:** Juan
- **Periodo:** Semana 11
- **Dependencias:** T-11, T-12
- **Descripción:** Creación de animaciones paso a paso que ilustren el flujo de datos y activación de caminos en el Datapath sincronizado con las transiciones ASM.
- **Criterios de aceptación:** La animación muestra claramente al menos una transacción completa de lectura/escritura.
- **Evidencia:** Archivo de presentación, GIF o video subido en `/docs/animations/`.

### [T-14] Sintetización y organización código Verilog — `Terminada`
- **Responsable:** Samuel
- **Periodo:** Semana 9 – Semana 12
- **Dependencias:** T-05, T-10, T-11
- **Descripción:** Codificación en Verilog sintetizable de los módulos (`i2c_master_top`, `i2c_fsm`, `i2c_datapath`, `csr_regs`), organización de archivos y verificación de síntesis.
- **Criterios de aceptación:** Código modular, comentado y sintetizado limpiamente sin latches ni errores críticos.
- **Evidencia:** Archivos `.v` en `/rtl/` y reporte de síntesis.

### [T-15] Verificación, pruebas y depuración — `Terminada`
- **Responsable:** Elkin / Samuel
- **Periodo:** Semana 11 – Semana 12
- **Dependencias:** T-14
- **Descripción:** Desarrollo de bancos de pruebas (testbenches) en Verilog incluyendo modelo conductual de EEPROM para simular escritura, lectura, NACK y tiempos I²C.
- **Criterios de aceptación:** Pruebas unitarias e integradas exitosas y formas de onda acordes al protocolo I²C.
- **Evidencia:** Testbenches en `/tb/` y capturas de formas de onda.

### [T-16] Integración hardware-software — `En desarrollo`
- **Responsable:** Samuel
- **Periodo:** Semana 14
- **Dependencias:** T-05, T-15
- **Descripción:** Conexión del periférico I²C Master al bus del procesador y desarrollo de rutinas/drivers en C o ensamblador para operar los registros CSR.
- **Criterios de aceptación:** El procesador configura el periférico, escribe datos en la EEPROM y los lee correctamente desde software.
- **Evidencia esperada:** Código del driver/firmware en `/sw/` y evidencia de ejecución mediante Pull Request.

### [T-17] Integración y funcionamiento del sistema — `Pendiente`
- **Responsable:** Equipo
- **Periodo:** Semana 14
- **Dependencias:** T-15, T-16
- **Descripción:** Pruebas integrales del sistema completo (Procesador + Periférico I²C + EEPROM) validando persistencia de datos y estabilidad operativa.
- **Criterios de aceptación:** Demostración funcional completa de ciclos de escritura y lectura verificados en simulación/hardware.
- **Evidencia esperada:** Video o capturas de prueba integral y reporte final mediante Pull Request.

### [T-18] Organización y documentación en GitHub — `Terminada`
- **Responsable:** Equipo
- **Periodo:** Semana 3 – Semana 14
- **Dependencias:** Ninguna (Transversal)
- **Descripción:** Mantenimiento de la estructura del repositorio (`README.md`, carpetas `/docs`, `/rtl`, `/tb`, `/sw`), gestión de ramas/PRs y actualización de estados.
- **Criterios de aceptación:** Repositorio limpio, `README.md` con instrucciones claras y tareas cerradas con evidencia verificable.
- **Evidencia:** Estructura consolidada en la rama `main` y `README.md` actualizado.
