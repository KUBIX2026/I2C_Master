/* I3 - driver del I2C validado en sim_i2c. */
#include <femtorv32.h>
#include "include/peripheral_registers.h"

/* Limite en iteraciones, no en milisegundos; evita espera infinita. */
#define POLL_LIMIT 100000u

uint32_t hw_i2c_read(uint32_t offset)
{
    volatile uint32_t *per = (volatile uint32_t *)I2C_BASE;
    if (offset != I2C_CTRL && offset != I2C_STATUS &&
        offset != I2C_DATA && offset != I2C_PRESCALER) return 0;
    return per[offset / 4u];
}

void hw_i2c_write(uint32_t offset, uint32_t value)
{
    volatile uint32_t *per = (volatile uint32_t *)I2C_BASE;
    if (offset == I2C_CTRL || offset == I2C_DATA ||
        offset == I2C_PRESCALER) per[offset / 4u] = value;
}

void hw_i2c_reset(void)
{
    /* Un solo acceso genera el strobe. No escribir cero despues. */
    hw_i2c_write(I2C_CTRL, I2C_CMD_SW_RST);
}

static int wait_ready(uint32_t *status)
{
    for (uint32_t i=0; i<POLL_LIMIT; ++i) {
        *status = hw_i2c_read(I2C_STATUS) & I2C_STATUS_MASK;
        if (*status & I2C_STATUS_READY) return HW_I2C_OK;
    }
    return HW_I2C_TIMEOUT;
}

int hw_i2c_init(void)
{
    hw_i2c_reset();
    hw_i2c_write(I2C_PRESCALER, I2C_TEST_PRESCALER);
    if (hw_i2c_read(I2C_PRESCALER) != I2C_TEST_PRESCALER)
        return HW_I2C_STATE;
    for (uint32_t i=0; i<POLL_LIMIT; ++i) {
        if ((hw_i2c_read(I2C_STATUS) & I2C_STATUS_MASK) == I2C_STATUS_READY)
            return HW_I2C_OK;
    }
    return HW_I2C_TIMEOUT;
}

/* Con el prescaler de prueba (249) el estado ocupado dura muchos ciclos
 * del CPU. Exigir READY=0 antes de READY|DONE evita aceptar DONE anterior.
 * La API de alto nivel supone que no se altera ese prescaler. */
static int command(uint32_t cmd, uint32_t expected, int require_hold)
{
    uint32_t s;
    int rc = wait_ready(&s);
    if (rc) return rc;
    if (require_hold && !(s & I2C_STATUS_BUS_HOLD)) return HW_I2C_STATE;
    hw_i2c_write(I2C_CTRL, cmd);
    uint32_t busy_seen = 0;
    for (uint32_t i=0; i<POLL_LIMIT; ++i) {
        s = hw_i2c_read(I2C_STATUS) & I2C_STATUS_MASK;
        if (!(s & I2C_STATUS_READY)) busy_seen = 1;
        if (busy_seen && (s & (I2C_STATUS_READY | I2C_STATUS_DONE)) ==
                         (I2C_STATUS_READY | I2C_STATUS_DONE)) {
            /* El nucleo genera STOP automaticamente ante NACK. */
            if (s & I2C_STATUS_ACK_ERR) return HW_I2C_NACK;
            return s == expected ? HW_I2C_OK : HW_I2C_STATE;
        }
    }
    return HW_I2C_TIMEOUT;
}

int hw_i2c_start(uint8_t address, uint8_t read_mode)
{
    if (address > I2C_ADDR_MASK || read_mode > 1u) return HW_I2C_ARG;
    return command(((uint32_t)address << I2C_ADDR_SHIFT) | I2C_CMD_START |
                   (read_mode ? I2C_CMD_RW : 0u), 0x07u, 0);
}

int hw_i2c_write_byte(uint8_t value)
{
    uint32_t s;
    int rc = wait_ready(&s);
    if (rc) return rc;
    if (!(s & I2C_STATUS_BUS_HOLD)) return HW_I2C_STATE;
    hw_i2c_write(I2C_DATA, value);
    return command(I2C_CMD_WRITE, 0x07u, 1);
}

int hw_i2c_read_byte(uint8_t *value, uint8_t last)
{
    if (!value || last > 1u) return HW_I2C_ARG;
    int rc = command(I2C_CMD_READ | (last ? I2C_CMD_STOP : 0u),
                     last ? 0x05u : 0x07u, 1);
    if (!rc) *value = (uint8_t)(hw_i2c_read(I2C_DATA) & I2C_DATA_MASK);
    return rc;
}

int hw_i2c_stop(void)
{
    return command(I2C_CMD_STOP, 0x05u, 1);
}
