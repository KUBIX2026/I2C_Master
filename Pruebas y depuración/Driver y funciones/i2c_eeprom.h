#ifndef KUBIX_I2C_EEPROM_H
#define KUBIX_I2C_EEPROM_H

#include <stddef.h>
#include "hwi2c.h"

#ifndef EEPROM_ADDR
#define EEPROM_ADDR 0x50u
#endif

#if EEPROM_ADDR < 0x50u || EEPROM_ADDR > 0x57u
#error "EEPROM_ADDR debe estar entre 0x50 y 0x57"
#endif

#define EEPROM_SIZE 0x8000u

/* Llamar una vez al arrancar. Las operaciones de este driver se serializan. */
int i2c_init(uint32_t clk_hz);
int eeprom_probe(void);
int eeprom_write(uint16_t addr, uint8_t dato);
int eeprom_read(uint16_t addr, uint8_t *dato);
int eeprom_write_block(uint16_t addr, const uint8_t *datos, size_t count);
int eeprom_read_block(uint16_t addr, uint8_t *datos, size_t count);

#endif
