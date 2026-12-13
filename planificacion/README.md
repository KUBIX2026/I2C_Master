# Planificación del proyecto — Digital 1 (Subgrupo I²C Master & EEPROM)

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
| **T-01** | Especificaciones y restricciones (consulta general del protocolo I²C) | Equipo | Semana 3 | Semana 5 | Ninguna | Pendiente | `/docs/` *(Pendiente PR)* |
| **T-02** | Caracterización modos de operación EEPROM (periférico) | Elkin | Semana 3 | Semana 5 | T-01 | Pendiente | `/docs/` *(Pendiente PR)* |
| **T-03** | Diagrama de alto nivel | Equipo | Semana 3 | Semana 5 | T-01, T-02 | Pendiente | `/docs/diagrams/` *(Pendiente PR)* |
| **T-04** | Diagrama bloque de caja negra | Elkin / Gabriel | Semana 6 | Semana 8 | T-03 | Pendiente | `/docs/diagrams/` *(Pendiente PR)* |
| **T-05** | Interfaz entre el procesador y los registros CSR | Elkin | Semana 6 | Semana 8 | T-03, T-04 | Pendiente | `/docs/` *(Pendiente PR)* |
| **T-06** | Diagrama ASMD de escritura | Gabriel / Elkin | Semana 6 | Semana 8 | T-04, T-05 | Pendiente | `/docs/diagrams/` *(Pendiente PR)* |
| **T-07** | Diagrama ASMD de lectura | Elkin / Gabriel | Semana 6 | Semana 8 | T-04, T-05 | Pendiente | `/docs/diagrams/` *(Pendiente PR)* |
| **T-08** | Diagrama de activación de señales – Escritura | Elkin / Samuel | Semana 6 | Semana 8 | T-06 | Pendiente | `/docs/diagrams/` *(Pendiente PR)* |
| **T-09** | Diagrama de activación de señales – Lectura | Elkin / Samuel | Semana 6 | Semana 8 | T-07 | Pendiente | `/docs/diagrams/` *(Pendiente PR)* |
| **T-10** | Diagrama de interconexión Controller–Datapath | Juan / Elkin | Semana 6 | Semana 8 | T-06, T-07 | Pendiente | `/docs/diagrams/` *(Pendiente PR)* |
| **T-11** | Diagrama interno del Datapath | Elkin | Semana 6 | Semana 8 | T-10 | Pendiente | `/docs/diagrams/` *(Pendiente PR)* |
| **T-12** | Diagrama de estados del controlador I²C Master | Juan | Semana 11 | Semana 11 | T-06, T-07, T-10 | Pendiente | `/docs/diagrams/` *(Pendiente PR)* |
| **T-13** | Animaciones diagramas, Datapath–ASM | Juan | Semana 11 | Semana 11 | T-11, T-12 | Pendiente | `/docs/animations/` *(Pendiente PR)* |
| **T-14** | Sintetización y organización código Verilog | Samuel | Semana 9 | Semana 12 | T-05, T-10, T-11 | Pendiente | `/rtl/` *(Pendiente PR)* |
| **T-15** | Verificación, pruebas y depuración | Elkin / Samuel | Semana 11 | Semana 12 | T-14 | Pendiente | `/tb/` *(Pendiente PR)* |
| **T-16** | Integración hardware-software | Samuel | Semana 14 | Semana 14 | T-05, T-15 | Pendiente | `/sw/` *(Pendiente PR)* |
| **T-17** | Integración y funcionamiento del sistema | Equipo | Semana 14 | Semana 14 | T-15, T-16 | Pendiente | `/docs/` *(Pendiente PR)* |
| **T-18** | Organización y documentación en GitHub | Equipo | Semana 3 | Semana 14 | Ninguna | En desarrollo | `README.md` y ramas |

---

## 2. Vista de Cronograma (Roadmap por Semanas)

| Tarea | Sem 3 | Sem 4 | Sem 5 | Sem 6 | Sem 7 | Sem 8 | Sem 9 | Sem 10 | Sem 11 | Sem 12 | Sem 13 | Sem 14 |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **T-01** Especificaciones protocolo I²C | 🟩 | 🟩 | 🟩 | | | | | | | | | |
| **T-02** Caracterización EEPROM | 🟩 | 🟩 | 🟩 | | | | | | | | | |
| **T-03** Diagrama de alto nivel | 🟩 | 🟩 | 🟩 | | | | | | | | | |
| **T-04** Diagrama caja negra | | | | 🟩 | 🟩 | 🟩 | | | | | | |
| **T-05** Interfaz procesador–CSR | | | | 🟩 | 🟩 | 🟩 | | | | | | |
| **T-06** Diagrama ASMD escritura | | | | 🟩 | 🟩 | 🟩 | | | | | | |
| **T-07** Diagrama ASMD lectura | | | | 🟩 | 🟩 | 🟩 | | | | | | |
| **T-08** Activación señales – Escritura | | | | 🟩 | 🟩 | 🟩 | | | | | | |
| **T-09** Activación señales – Lectura | | | | 🟩 | 🟩 | 🟩 | | | | | | |
| **T-10** Interconexión Controller–Datapath | | | | 🟩 | 🟩 | 🟩 | | | | | | |
| **T-11** Diagrama interno Datapath | | | | 🟩 | 🟩 | 🟩 | | | | | | |
| **T-14** Sintetización y código Verilog | | | | | | | 🟩 | 🟩 | 🟩 | 🟩 | | |
| **T-12** Diagrama estados I²C Master | | | | | | | | | 🟩 | | | |
| **T-13** Animaciones Datapath–ASM | | | | | | | | | 🟩 | | | |
| **T-15** Verificación, pruebas y depuración | | | | | | | | | 🟩 | 🟩 | | |
| **T-16** Integración hardware–software | | | | | | | | | | | | 🟩 |
| **T-17** Integración y funcionamiento sistema | | | | | | | | | | | | 🟩 |
| **T-18** Organización y doc. en GitHub | 🟩 | 🟩 | 🟩 | 🟩 | 🟩 | 🟩 | 🟩 | 🟩 | 🟩 | 🟩 | 🟩 | 🟩 |

---

## 3. Especificación detallada de tareas

### [T-01] Especificaciones y restricciones (consulta general del protocolo)
- **Responsable:** Equipo
- **Periodo:** Semana 3 – Semana 5
- **Dependencias:** Ninguna
- **Descripción:** Consulta técnica del protocolo I²C (tiempos de setup/hold, frecuencias estándar/rápida, condiciones START/STOP, ACK/NACK y direccionamiento de 7 bits) y definición de restricciones del proyecto.
- **Criterios de aceptación:** Documento técnico aprobado por el subgrupo con parámetros eléctricos/temporales y restricciones de reloj definidas.
- **Evidencia esperada:** Documento técnico en `/docs/` y Pull Request enlazado.

### [T-02] Caracterización modos de operación EEPROM (periférico)
- **Responsable:** Elkin
- **Periodo:** Semana 3 – Semana 5
- **Dependencias:** T-01
- **Descripción:** Análisis de la hoja de datos de la memoria EEPROM periférica: tramas de escritura (Byte Write, Page Write), lectura (Current Address, Random Read, Sequential Read) y tiempo de ciclo de escritura ($t_{WR}$).
- **Criterios de aceptación:** Tramas y tiempos de espera documentados sin ambigüedades respecto a bytes de control y direcciones.
- **Evidencia esperada:** Documento de caracterización en `/docs/` y Pull Request enlazado.

### [T-03] Diagrama de alto nivel
- **Responsable:** Equipo
- **Periodo:** Semana 3 – Semana 5
- **Dependencias:** T-01, T-02
- **Descripción:** Diseño del diagrama arquitectónico general mostrando la interacción entre
